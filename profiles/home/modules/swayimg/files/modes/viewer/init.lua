require("modes/viewer/text")
require("modes/viewer/bindings")

swayimg.viewer.default_scale = "fit"
swayimg.viewer.set_window_background(0xff111111)
swayimg.viewer.set_image_background(0xff111111)
swayimg.viewer.mark_color = 0xffffffff

if swayimg.appid == "swayimg-pin" then
  swayimg.overlay = false

  local window_ready = false

  local function fit_window_to_image()
    local image = swayimg.viewer.get_image()
    if not image then
      return
    end

    local scale = 1
    local workspace = io.popen("swaymsg -rt get_workspaces | jq '.[] | select(.focused).rect | .width, .height'")
    if workspace then
      local width, height = workspace:read("*n", "*n")
      workspace:close()
      if width and height then
        scale = math.min(1, width / image.width, height / image.height)
      end
    end

    swayimg.set_window_size(
      math.max(1, math.floor(image.width * scale)),
      math.max(1, math.floor(image.height * scale))
    )
    swayimg.viewer.set_fix_scale("fit")
  end

  swayimg.viewer.on_image_change(function()
    if window_ready then
      fit_window_to_image()
    end
  end)

  swayimg.on_window_resize(function()
    if not window_ready then
      window_ready = true
      fit_window_to_image()
      return
    end
    if swayimg.mode == "viewer" then
      swayimg.viewer.set_fix_scale("fit")
    end
  end)
end
