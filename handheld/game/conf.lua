function love.conf(t)
  t.identity = 'skydash'
  t.version = '11.5'
  t.window.title = 'Sky Dash'
  t.window.width = 640
  t.window.height = 480
  t.window.fullscreen = true
  t.window.fullscreentype = 'desktop'
  t.window.resizable = true
  t.window.vsync = 1
  t.window.msaa = 2
  t.modules.physics = false
  t.modules.video = false
  t.modules.touch = false
end
