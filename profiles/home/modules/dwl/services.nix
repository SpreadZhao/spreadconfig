{
  config,
  inputs,
  pkgs,
  ...
}:
let
  # Work around two xwayland-satellite 0.8.3 bugs in private-seat sessions:
  # 1. Xwayland spawns before Connection::connect_to_env(), so WAYLAND_SOCKET
  #    leaks to Xwayland and consumes the private socket instead of the internal
  #    xwls socket.
  # 2. SelectionStates::seat_created() overwrites clipboard/primary data devices
  #    on each new wl_seat (upstream #554). Keep selection sync bound to the
  #    first seat, clear last_kb_serial on keyboard leave, and skip publishing
  #    background X11 selections without a matching seat serial so Wayland-to-X11
  #    paste is not blocked.
  # Remove each workaround once fixed upstream.
  xwaylandSatellite = pkgs.xwayland-satellite.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
            substituteInPlace src/lib.rs \
              --replace-fail \
                '.env("WAYLAND_DISPLAY", socket.socket_name().unwrap())' \
                '.env("WAYLAND_DISPLAY", socket.socket_name().unwrap())
                .env_remove("WAYLAND_SOCKET")'

            substituteInPlace src/server/selection.rs \
              --replace-fail \
                'pub(super) struct SelectionStates<S: X11Selection> {
          clipboard: Option<SelectionState<S, Clipboard>>,
          primary: Option<SelectionState<S, Primary>>,
      }' \
                'pub(super) struct SelectionStates<S: X11Selection> {
          seat: Option<WlSeat>,
          clipboard: Option<SelectionState<S, Clipboard>>,
          primary: Option<SelectionState<S, Primary>>,
      }' \
              --replace-fail \
                '        Self {
                  clipboard: DataDeviceManagerState::bind(global_list, qh)' \
                '        Self {
                  seat: None,
                  clipboard: DataDeviceManagerState::bind(global_list, qh)' \
              --replace-fail \
                '    pub fn seat_created(&mut self, qh: &QueueHandle<MyWorld>, seat: &WlSeat) {
              if let Some(c) = &mut self.clipboard {' \
                '    pub fn seat_created(&mut self, qh: &QueueHandle<MyWorld>, seat: &WlSeat) {
              if self.seat.is_some() {
                  return;
              }
              self.seat = Some(seat.clone());
              if let Some(c) = &mut self.clipboard {' \
              --replace-fail \
                '    pub(crate) fn set_selection_source<T: SelectionType>(&mut self, selection: &Rc<S>) {
              if let Some(state) = T::selection_state(&mut self.selection_states) {
                  let src = T::create_source(&state.manager, &self.qh, selection.mime_types());
                  let data = SelectionData::X11 {
                      inner: src,
                      data: Rc::downgrade(selection),
                  };
                  let SelectionData::X11 { inner, .. } = state.source.insert(data) else {
                      unreachable!();
                  };
                  if let Some(serial) = self
                      .last_kb_serial
                      .as_ref()
                      .map(|(_seat, serial)| serial)
                      .copied()
                  {
                      T::set_selection(inner, state.device.as_ref().unwrap(), serial);
                  }
              }
          }' \
                '    pub(crate) fn set_selection_source<T: SelectionType>(&mut self, selection: &Rc<S>) {
              let Some(serial) = self
                  .last_kb_serial
                  .as_ref()
                  .filter(|(seat, _)| self.selection_states.seat.as_ref() == Some(seat))
                  .map(|(_seat, serial)| *serial)
              else {
                  return;
              };
              if let Some(state) = T::selection_state(&mut self.selection_states) {
                  let src = T::create_source(&state.manager, &self.qh, selection.mime_types());
                  let data = SelectionData::X11 {
                      inner: src,
                      data: Rc::downgrade(selection),
                  };
                  let SelectionData::X11 { inner, .. } = state.source.insert(data) else {
                      unreachable!();
                  };
                  T::set_selection(inner, state.device.as_ref().unwrap(), serial);
              }
          }'

            substituteInPlace src/server/event.rs \
              --replace-fail \
                '            client::wl_keyboard::Event::Leave { serial, surface } => {
                      if !surface.is_alive() {' \
                '            client::wl_keyboard::Event::Leave { serial, surface } => {
                      if let Some(leaving_seat) = data.get::<&client::wl_seat::WlSeat>() {
                          if state
                              .last_kb_serial
                              .as_ref()
                              .is_some_and(|(seat, _)| seat == &*leaving_seat)
                          {
                              state.last_kb_serial = None;
                          }
                      }
                      if !surface.is_alive() {'
    '';
  });

  dwlX11 = pkgs.writeShellApplication {
    name = "dwl-x11";
    runtimeInputs = [
      config.wayland.windowManager.dwl.finalPackage
      xwaylandSatellite
      pkgs.bash
      pkgs.coreutils
      pkgs.findutils
      pkgs.gawk
      pkgs.gnused
      pkgs.util-linux
      pkgs.xauth
      pkgs.xclip
    ];
    text = ''
      exec "${inputs.personal-skills}/skills/computer-use/scripts/xwayland" "$@"
    '';
  };
in
{
  systemd.user.targets.dwl-session = {
    Unit = {
      Description = "dwl compositor session";
      BindsTo = [ "graphical-session.target" ];
      Wants = [
        "graphical-session-pre.target"
        "xdg-desktop-autostart.target"
      ];
      Before = [
        "graphical-session.target"
        "xdg-desktop-autostart.target"
      ];
      After = [ "graphical-session-pre.target" ];
    };
  };

  home.packages = [
    xwaylandSatellite
    dwlX11
  ];
  systemd.user.packages = [ xwaylandSatellite ];
  xdg.configFile."systemd/user/graphical-session.target.wants/xwayland-satellite.service".source =
    "${xwaylandSatellite}/share/systemd/user/xwayland-satellite.service";
}
