swayimg.mode = "viewer"
swayimg.imagelist.order = "none"

if swayimg.appid ~= "swayimg-pin" then
  swayimg.on_window_resize(function()
    if swayimg.mode == "viewer" then
      swayimg.viewer.set_fix_scale("fit")
    end
  end)
end
