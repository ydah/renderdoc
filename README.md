# RenderDoc for Ruby

`renderdoc` exposes RenderDoc's in-application API to Ruby through FFI. It lets a renderer capture a precise block of GPU work, schedule future frame captures, annotate captures, and launch the replay UI without bundling RenderDoc itself.

The gem requires Ruby 3.2 or newer, `ffi`, and RenderDoc with in-application API 1.6.0 or newer.

## Installation

Add the gem to your bundle:

```ruby
gem "renderdoc"
```

Then run `bundle install`.

RenderDoc must already be loaded into the Ruby process. Launch the application from the RenderDoc UI, or on Linux preload the library:

```sh
LD_PRELOAD=librenderdoc.so bundle exec ruby app.rb
```

On Windows, launch the application from RenderDoc so `renderdoc.dll` is present in the process. RenderDoc does not officially support macOS; `RenderDoc.available?` therefore returns `false` there. For Metal applications, use Xcode GPU Frame Capture.

The gem only looks up an existing module. Requiring it never loads or injects RenderDoc by itself.

## Capturing frames

```ruby
require "renderdoc"

if RenderDoc.available?
  RenderDoc.capture_path_template = "captures/stagecraft"

  RenderDoc.capture(title: "Bloom pass") do
    renderer.render(scene, camera)
  end
end
```

`capture` returns the block result. If the block raises, it calls `DiscardFrameCapture` and re-raises the original exception. RenderDoc rejects nested or overlapping captures:

```ruby
RenderDoc.capture(device: device_pointer, window: native_window_pointer) do
  renderer.render(scene, camera)
end
```

Pass `nil` for either pointer to use RenderDoc's wildcard matching. For Vulkan, pass the dispatch-table pointer described by `RENDERDOC_DEVICEPOINTER_FROM_VKINSTANCE`, not the `VkInstance` handle itself.

To capture upcoming frames without changing the render loop:

```ruby
RenderDoc.trigger_capture
RenderDoc.trigger_capture(frames: 3)
```

## Captures and the replay UI

```ruby
RenderDoc.api_version
# => [1, 6, 0] (or a newer compatible version)

RenderDoc.captures.each do |capture|
  puts "#{capture.path} at #{capture.timestamp.iso8601}"
end

RenderDoc.comments = "scene=atrium commit=abc123"
RenderDoc.set_capture_comments("regression case", path: "/tmp/frame.rdc")

pid = RenderDoc.launch_replay_ui(connect: true)
RenderDoc.show_replay_ui if RenderDoc.target_control_connected?
```

`Capture#timestamp` is a UTC `Time`. Capture paths are UTF-8 strings reported by RenderDoc; a listed file may have been deleted later from the UI.

## Options, overlay, and keys

```ruby
RenderDoc.overlay = false
RenderDoc.capture_keys = [:f12]
RenderDoc.focus_toggle_keys = [:f11]

RenderDoc.option(:api_validation, true)
RenderDoc.option(:delay_for_debugger, 3)
RenderDoc.option_value(:api_validation)
```

Options from the API 1.6.0 header are accepted in snake case. Input buttons include `:f1` through `:f12`, letters, digits, navigation keys, `:print_screen`, and `:pause`. Unknown symbols and invalid values raise `ArgumentError` before entering FFI.

## Behavior when RenderDoc is absent

Calls other than `available?` raise `RenderDoc::NotAttachedError` by default. Applications that treat capture support as entirely optional can opt into no-op behavior:

```ruby
RenderDoc.configure(unavailable: :noop)

RenderDoc.capture { renderer.render(scene, camera) } # still renders
RenderDoc.trigger_capture                            # => false
RenderDoc.captures                                   # => []
```

An attached RenderDoc version that cannot provide API 1.6.0 raises `RenderDoc::VersionError`. A failed `EndFrameCapture` raises `RenderDoc::CaptureError`.

## stagecraft integration

`FrameTrigger` parses `STAGECRAFT_RENDERDOC=frame:N` and fires once. A frame loop can soft-require this gem and keep working when it is not installed:

```ruby
begin
  require "renderdoc"
  renderdoc_trigger = RenderDoc::FrameTrigger.from_environment
rescue LoadError
  renderdoc_trigger = nil
end

frame_number = 0
loop do
  renderdoc_trigger&.tick(frame_number)
  renderer.render
  frame_number += 1
end
```

Run it through RenderDoc with, for example, `STAGECRAFT_RENDERDOC=frame:120`.

## RSpec failure captures

Require the optional integration from the spec helper:

```ruby
require "renderdoc/rspec"
```

Then tag examples whose scene can safely be rendered a second time:

```ruby
it "renders the bloom pass", :renderdoc_on_failure do
  render_and_compare
end
```

When the example fails and RenderDoc is attached, the helper re-runs that example body once inside `RenderDoc.capture`, preserves the original failure, and prints the new `.rdc` path in RSpec's output. Do not apply the tag to examples with non-repeatable external side effects.

## Development

Run the unit suite with:

```sh
bundle exec rake
```

The Linux integration spec is tagged `:renderdoc` and normally excluded. CI runs it under `renderdoccmd`, Xvfb, SDL2, and Mesa software OpenGL, then verifies both `GetNumCaptures` and the generated `.rdc` file.

The ABI constants in `lib/renderdoc/native/generated.rb` come from RenderDoc v1.25's `renderdoc_app.h`. Regenerate them after reviewing an upstream header change:

```sh
ruby script/generate_native_api.rb path/to/renderdoc_app.h lib/renderdoc/native/generated.rb
```

## License

The gem is available under the [MIT License](LICENSE.txt). RenderDoc is a separate project and is not distributed with this gem.
