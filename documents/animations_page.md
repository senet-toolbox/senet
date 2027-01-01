{#animation}

# Animation

#### Vapor's animation system lets you create smooth, performant css animations entirely in Zig.

**Vapor treats animations like everything else: data.**

```zig
const Vapor = @import("vapor");
const Animation = Vapor.Animation;

const bounce_animation = Animation.init("bounce")
    .prop(.translateY, 0, -20)
    .prop(.scale, 1, 1.1)
    .duration(300)
    .easing(.easeOutBack)
    .iterations(2);

fn init() void {
    bounce_animation.build();
}
```

{#quick-start}

### Quickstart

Animations in Vapor are created using the `Animation` struct. You define properties to animate,
timing, and easing, then call `.build()` to register it.

⚠️ **Important:** Call `.build()` in an init function, after `Vapor.init`. Vapor writes the animations into the page once, after the first render, so one that is built later never plays.

```zig
const Vapor = @import("vapor");
const Animation = Vapor.Animation;
const Row = Vapor.Row;
const Text = Vapor.Text;

const fadeIn = Animation.init("fadeIn")
        .prop(.opacity, 0, 1)
        .duration(500)
        .fill(.forwards);

fn init() void {
    fadeIn.build();
}

fn render() void {
    // use it on any element
    Row().animationEnter("fadeIn").children({
        Text("hello world!").end();
    });
}
```

{#core-concepts}

## Core Concepts

Animations in Vapor work through three main concepts:

1. **properties** - what values change (opacity, position, scale, etc.)
2. **timing** - duration, delay, easing, iterations
3. **keyframes** - for complex multi-step animations

### Defining Animations as Constants

You can define animations as compile-time constants, then call `.build()` in your init function:

```zig
const Vapor = @import("vapor");
const Animation = Vapor.Animation;

// define at comptime
const spinner: Animation = Animation.init("spin")
    .easing(.easeInOut)
    .duration(100)
    .prop(.rotate, 0, 180);

const fadeIn: Animation = Animation.init("fadeIn")
    .prop(.opacity, 0, 1)
    .duration(300)
    .fill(.forwards);

fn init() void {
    // build at runtime
    spinner.build();
    fadeIn.build();

    Vapor.Page(.{ .route = "/" }, render, null);
}

fn render() void {
    Vapor.Row().animationEnter("fadeIn").children({
        Vapor.Text("⟳").animation("spin").end();
    });
}
```

{#property-types}

### Property Types

Vapor supports a wide range of animatable properties through the `AnimationType` enum:

#### transforms

1. `.translateX`, `.translateY`, `.translateZ` - position movement
2. `.scale`, `.scaleX`, `.scaleY` - scaling
3. `.rotate`, `.rotateX`, `.rotateY`, `.rotateZ` - rotation
4. `.skewX`, `.skewY` - skewing

#### visual

1. `.opacity` - transparency
2. `.blur`, `.brightness`, `.saturate` - filters
3. `.backgroundColor` - a color, set with [`.setColor`](#keyframe-animations)
4. `.textShadow` - a shadow, set with [`.setShadow`](#keyframe-animations)
5. `.strokeDashoffset` - how far the line of an svg is drawn

#### layout

1. `.width`, `.height` - size
2. `.top`, `.bottom`, `.left`, `.right` - positioning
3. `.marginTop`, `.marginBottom`, `.marginLeft`, `.marginRight` - margins
4. `.paddingTop`, `.paddingBottom`, `.paddingLeft`, `.paddingRight` - padding
5. `.borderRadius`, `.borderWidth` - borders

{#basic-animations}

## Basic Animations

The simplest way to create an animation is with the `.prop()` method.
It takes a property type, a starting value, and an ending value.

```zig
const Vapor = @import("vapor");
const Animation = Vapor.Animation;

// fade from invisible to visible
const fadeIn = Animation.init("fadeIn")
        .prop(.opacity, 0, 1);

const slideIn = Animation.init("slideIn")
        .prop(.translateX, -100, 0);

const growIn = Animation.init("growIn")
        .prop(.scale, 0.5, 1)
        .prop(.opacity, 0, 1);

export fn init() void {
    fadeIn.build();
    slideIn.build();
    growIn.build();
}
```

You can chain multiple `.prop()` calls to animate several properties simultaneously. An animation takes up to 8; more are ignored.

{#timing-controls}

## Timing Controls

Vapor provides full control over animation timing:

```zig
const customTiming = Vapor.Animation.init("customTiming")
    .prop(.translateY, 0, 50)
    .duration(1000) // 1 second
    .delay(200) // wait 200ms before starting
    .easing(.easeInOut) // smooth start and end
    .fill(.forwards); // keep final state
```

### duration and delay

Both `.duration()` and `.delay()` accept milliseconds:

```text
.duration(500)  // animation takes 500ms
.delay(100)     // wait 100ms before starting
```

### iteration count

Control how many times the animation plays:

```text
.iterations(3)  // play 3 times
.infinite()     // loop forever
```

### direction

Control the playback direction:

```text
.dir(.normal)           // play forward
.dir(.reverse)          // play backward
.dir(.alternate)        // forward then backward
.dir(.alternateReverse) // backward then forward
```

### fill mode

Control what happens before and after the animation:

```text
.fill(.none)      // back to how it looked before
.fill(.forwards)  // keep final state
.fill(.backwards) // apply initial state during delay
.fill(.both)      // both forwards and backwards
```

{#easing-functions}

## Easing Functions

Vapor includes a comprehensive set of easing functions:

#### basic

- `.linear` - constant speed
- `.ease` - default browser easing
- `.easeIn` - start slow
- `.easeOut` - end slow
- `.easeInOut` - slow start and end

#### quad (power of 2)

- `.easeInQuad`
- `.easeOutQuad`
- `.easeInOutQuad`

#### cubic (power of 3)

- `.easeInCubic`
- `.easeOutCubic`
- `.easeInOutCubic`

#### back (overshoot)

- `.easeInBack` - pull back before animating
- `.easeOutBack` - overshoot then settle
- `.easeInOutBack` - both effects

#### bounce

- `.easeOutBounce` - overshoots once, the same curve as `.easeOutBack`

For a real bounce, use the presets `bounceIn` and `bounceOut` below.

```zig
const Vapor = @import("vapor");
const Animation = Vapor.Animation;

// bouncy button press
const buttonPress = Animation.init("buttonPress")
    .prop(.scale, 1, 0.95)
    .duration(100)
    .easing(.easeOutBack);
```

{#keyframe-animations}

## Keyframe Animations

For complex, multi-step animations, use the keyframe API with `.at()` and `.set()`:

```zig
const Vapor = @import("vapor");
const Animation = Vapor.Animation;

const glitch = Animation.init("glitch")
    .at(0)
        .set(.translateX, 0)
        .set(.opacity, 1)
    .at(20)
        .set(.translateX, -5)
        .set(.opacity, 0.8)
    .at(40)
        .set(.translateX, 5)
        .set(.opacity, 1)
    .at(60)
        .set(.translateX, -3)
        .set(.opacity, 0.9)
    .at(80)
        .set(.translateX, 3)
        .set(.opacity, 1)
    .at(100)
        .set(.translateX, 0)
        .set(.opacity, 1)
    .duration(200)
    .infinite();

fn init() void {
    glitch.build();
}
```

An animation has up to 12 keyframes, with up to 8 properties each. More are ignored.

### keyframe methods

#### `.at(percent)`

Sets the current keyframe position (0-100):

```text
.at(0)    // start of animation (0%)
.at(50)   // middle of animation (50%)
.at(100)  // end of animation (100%)
```

#### `.set(property, value)`

Adds a property value at the current keyframe:

```text
.at(0).set(.opacity, 0).set(.scale, 0.5)
.at(100).set(.opacity, 1).set(.scale, 1)
```

#### `.setUnit(property, value, unit)`

Adds a property with a specific unit:

```text
.at(50).setUnit(.translateX, 50, .percent)  // 50%
.at(100).setUnit(.rotate, 180, .deg)        // 180deg
```

#### `.setColor(property, color)`

Adds a color property at the current keyframe:

```text
.at(0).setColor(.backgroundColor, .red)
.at(100).setColor(.backgroundColor, .blue)
```

#### `.setShadow(property, shadow)`

Adds a shadow at the current keyframe, for `.textShadow`.

#### `.setAll(properties)`

Sets several properties at once:

```text
.at(20).setAll(.{ .translateX = -8, .skewX = -10, .opacity = 0.9 })
```

#### `.reset()`, `.clear(properties)` and `.autoReset()`

These put properties back to how they are without an animation. `.reset()` does it at the current keyframe for everything the animation uses, `.clear(&.{ .skewX })` for the ones you name, and `.autoReset()` adds a keyframe at 100% that resets everything:

```zig
const nudge = Vapor.Animation.init("nudge")
    .at(0).set(.translateX, 0)
    .at(30).setAll(.{ .translateX = -8, .skewX = -10 })
    .at(60).set(.translateX, 8).clear(&.{.skewX})
    .autoReset()
    .duration(250);
```

{#units}

## Units

Vapor supports multiple units for different property types:

- `.px` - pixels (default for most properties)
- `.percent` - percentage
- `.em` - relative to font size
- `.rem` - relative to root font size
- `.vw` - viewport width
- `.vh` - viewport height
- `.deg` - degrees (default for rotation)
- `.none` - unitless (default for opacity, scale)

```zig
// explicit unit control
const slidePercent = Vapor.Animation.init("slidePercent")
    .propUnit(.translateX, 0, 100, .percent);
```

{#presets}

## Presets

Vapor includes common animation presets you can use directly:

#### fade animations

```text
Animation.fadeIn("myFadeIn")
Animation.fadeOut("myFadeOut")
```

#### slide animations

```text
Animation.slideInLeft("slideL", 100)   // slide from 100px left
Animation.slideInRight("slideR", 100)  // slide from 100px right
Animation.slideInUp("slideU", 100)     // slide from 100px below
Animation.slideInDown("slideD", 100)   // slide from 100px above

Animation.slideOutLeft("outL", 100)
Animation.slideOutRight("outR", 100)
Animation.slideOutUp("outU", 100)
Animation.slideOutDown("outD", 100)
```

#### zoom animations

```text
Animation.zoomIn("zoomIn")
Animation.zoomOut("zoomOut")
```

#### continuous animations

```text
Animation.spin("spinner")   // 360° rotation, infinite
Animation.pulse("pulse")    // subtle scale pulse, infinite
```

There are many more, see the [list of presets](#api-reference).

### using presets

Presets return an `Animation` struct, so you can further customize them. Like any other animation, call `.build()` on it in your init function:

```zig
// customize a preset
const customFade = Vapor.Animation.fadeIn("customFade")
    .duration(800)
    .easing(.easeOutCubic);
```

{#exit-animations}

## Exit Animations

Vapor supports exit animations for elements being removed from the DOM.
When an element with an exit animation is removed, Vapor automatically:

1. plays the exit animation
2. waits for it to complete
3. removes the element from the DOM

⚠️ The element is removed after one second at the latest, and the delay counts too. A longer exit animation is cut off.

```zig
const Vapor = @import("vapor");
const Animation = Vapor.Animation;
const Row = Vapor.Row;
const Text = Vapor.Text;

// define as constants
const anim_enter = Animation.init("toast-enter")
    .prop(.translateY, -20, 0)
    .prop(.opacity, 0, 1)
    .duration(300)
    .easing(.easeOut)
    .fill(.forwards);

const anim_exit = Animation.init("toast-exit")
    .prop(.opacity, 1, 0)
    .prop(.scale, 1, 0.95)
    .duration(200)
    .easing(.easeIn)
    .fill(.forwards);

export fn init() void {
    anim_enter.build();
    anim_exit.build();
    Vapor.Page(.{ .route = "/" }, render, null);
}

fn render() void {
    // pass the animation names for enter/exit
    Row()
        .animationEnter("toast-enter")
        .animationExit("toast-exit")
        .children({
            Text("i will animate in and out!").end();
    });
}
```

{#transitions}

## Transitions

In addition to keyframe animations, Vapor supports CSS transitions for smooth property changes.
Use the `.transition()` builder method to define which properties should animate when changed:

```zig
const Vapor = @import("vapor");
const Row = Vapor.Row;
const Text = Vapor.Text;

var scale_value: f16 = 1;
var top_offset: f32 = 0;

fn render() void {
    Row()
        .transition(.{
            .properties = &.{ .top, .scale, .opacity, .transform },
            .duration = 200,
            .timing = .easeInOut,
        })
        .scale(scale_value)
        .pos(.tr(.px(top_offset), .px(0), .absolute))
        .children({
            Text("smooth transitions!").end();
    });
}
```

`.duration(ms)` is the short form. It animates how an element looks (colours, opacity, shadow, corners, transform and filters) over `ms` milliseconds,
and so does a `.transition(...)` that names no properties. Size, position and spacing do **not** animate unless you name them;
otherwise they would animate whenever an element is reused for other content, or the window crosses a breakpoint.

```zig
var selected: bool = false;
var sidebar_width: f32 = 240;

fn render() void {
    // the colour fades
    Row().background(if (selected) .palette(.tint) else .transparent).duration(150).children({
        Text("Row").end();
    });

    // looks, and width
    Row()
        .transition(.{ .properties = &.{ .look, .width }, .duration = 200 })
        .width(.px(sidebar_width))
        .children({
            Text("Sidebar").end();
        });
}
```

Other choices for `.properties`:

```text
.transition(.{ .properties = &.{ .opacity, .border_radius }, .duration = 200 })
.transition(.{ .properties = &.{.layout}, .duration = 200 }) // size, spacing and place
.transition(.{ .properties = &.{.all}, .duration = 200 })    // everything
```

Each property is its css name in snake_case: `.border_radius` animates `border-radius`, `.stroke_dashoffset` animates `stroke-dashoffset`.
Three of them are groups:

- `.look` - colours, opacity, shadow, corners, outline, transform and filters (what `.duration(ms)` animates)
- `.layout` - width and height and their limits, padding, margin, gap, border width, top/right/bottom/left
- `.all` - every property

A property listed twice, directly or through a group, is animated once.
The names `.none`, `.linear`, `.x_position`, `.y_position` and `.rotation` are deprecated: use `.look`, `.all`, `.translate` and `.rotate`.

`.transition(...)` takes `.properties`, `.duration` (ms, default 300), `.timing` (an easing, default `.ease`) and `.delay` (ms).
`.duration(ms)` replaces any `.transition(...)` set before it.

{#collapse}

### Opening and closing

`Vapor.Collapse(open)` is a box that animates open to its content's height, whatever that is, and shut to nothing, over 150ms, without moving its content.
Shut, its content leaves the tab order and is hidden from screen readers. Style it like a `Box`: the calls apply to the content, so its padding folds away too.

```zig
const Vapor = @import("vapor");
const Button = Vapor.Button;
const Collapse = Vapor.Collapse;
const Text = Vapor.Text;

var is_open: bool = false;

fn toggle() void {
    is_open = !is_open;
}

fn render() void {
    Button(toggle, .{}).children({
        Text("What is Vapor?").end();
    });
    Collapse(is_open)
        .padding(.all(12))
        .children({
            Text("A UI framework in Zig.").end();
        });
}
```

Transitions are ideal for:

- hover effects
- state-driven position/size changes
- interactive ui feedback

Use keyframe animations for:

- complex multi-step sequences
- entrance/exit animations
- continuous loops (spinners, pulses)

{#animations-on-the-mac}

### In a Mac window

Animations and transitions also work in an app's own Mac window. With Reduce motion on in System Settings, only colours and opacity change, and nothing moves. An element with an exit animation gives up its place at once. See [Mac Apps](/docs/vapor/concepts/mac-apps).

{#complete-example}

## Complete Example

Here's a complete example showing various animation techniques:

```zig
const Vapor = @import("vapor");
const Animation = Vapor.Animation;
const Row = Vapor.Row;
const Text = Vapor.Text;
const Button = Vapor.Button;
const Center = Vapor.Center;

var show_modal: bool = false;

// define animations as constants
const modalIn = Animation.init("modalIn")
    .prop(.scale, 0.8, 1)
    .prop(.opacity, 0, 1)
    .duration(300)
    .easing(.easeOutBack)
    .fill(.forwards);

const modalOut = Animation.init("modalOut")
    .prop(.scale, 1, 0.8)
    .prop(.opacity, 1, 0)
    .duration(200)
    .easing(.easeIn)
    .fill(.forwards);

const spinner = Animation.init("spin")
    .prop(.rotate, 0, 360)
    .duration(1000)
    .easing(.linear)
    .infinite();

const buttonHover = Animation.init("buttonHover")
    .prop(.scale, 1, 1.05)
    .prop(.translateY, 0, -2)
    .duration(150)
    .easing(.easeOut);

export fn init() void {
    Vapor.init(.{});
    // register all animations
    modalIn.build();
    modalOut.build();
    spinner.build();
    buttonHover.build();

    Vapor.Page(.{ .route = "/" }, render, null);
}

fn toggleModal() void {
    show_modal = !show_modal;
}

fn render() void {
    Center().children({
        Button(toggleModal, .{})
            .hover(.{ .animation = "buttonHover" })
            .children({
                Text("toggle modal").end();
        });

        if (show_modal) {
            Row()
                .animationEnter("modalIn")
                .animationExit("modalOut")
                .background(.white)
                .padding(.all(24))
                .radius(.all(12))
                .shadow(.card(.black))
                .children({
                    Text("hello from modal!").font(18, 600, .black).end();
            });
        }
    });
}
```

{#api-reference}

## API Reference

### Animation struct

| method                           | description                                |
| -------------------------------- | ------------------------------------------ |
| `init(name)`                     | create a new animation with the given name |
| `prop(type, from, to)`           | add a property to animate                  |
| `propUnit(type, from, to, unit)` | add a property with custom unit            |
| `at(percent)`                    | set keyframe position (0-100)              |
| `set(type, value)`               | set property at current keyframe           |
| `setUnit(type, value, unit)`     | set property with unit at keyframe         |
| `setColor(type, color)`          | set color property at keyframe             |
| `setShadow(type, shadow)`        | set shadow property at keyframe            |
| `setAll(properties)`             | set several properties at keyframe         |
| `reset()`                        | reset all used properties at keyframe      |
| `clear(types)`                   | reset the named properties at keyframe     |
| `autoReset()`                    | reset all used properties at 100%          |
| `duration(ms)`                   | set animation duration in milliseconds     |
| `delay(ms)`                      | set animation delay in milliseconds        |
| `easing(fn)`                     | set easing function                        |
| `fill(mode)`                     | set fill mode                              |
| `dir(direction)`                 | set animation direction                    |
| `iterations(count)`              | set iteration count                        |
| `infinite()`                     | loop animation forever                     |
| `build()`                        | register the animation                     |

### presets

| preset                          | description                 |
| ------------------------------- | --------------------------- |
| `fadeIn(name)`                  | fade from 0 to 1 opacity    |
| `fadeOut(name)`                 | fade from 1 to 0 opacity    |
| `slideInLeft(name, distance)`   | slide in from left          |
| `slideInRight(name, distance)`  | slide in from right         |
| `slideInUp(name, distance)`     | slide in from bottom        |
| `slideInDown(name, distance)`   | slide in from top           |
| `slideOutLeft(name, distance)`  | slide out to left           |
| `slideOutRight(name, distance)` | slide out to right          |
| `slideOutUp(name, distance)`    | slide out to top            |
| `slideOutDown(name, distance)`  | slide out to bottom         |
| `zoomIn(name)`                  | scale from 0 to 1           |
| `zoomOut(name)`                 | scale from 1 to 0           |
| `spin(name)`                    | 360° infinite rotation      |
| `pulse(name)`                   | subtle infinite scale pulse |

Most of the others take only a name, like `Animation.tada("tada")`:

- **attention**: `bounce`, `shake`, `shakeY`, `wobble`, `jello`, `heartbeat`, `rubberBand`, `tada`, `swing`, `flash`, `blink`
- **entrances**: `bounceIn`, `bounceInDown`, `bounceInUp`, `flipIn`, `flipInX`, `rotateIn`, `rollIn`, `lightSpeedIn`, `expandIn`, `expandInY`, `zoomInRotate`, `unblur`
- **exits**: `bounceOut`, `bounceOutDown`, `bounceOutUp`, `flipOut`, `rotateOut`, `rollOut`, `lightSpeedOut`, `shrinkOut`, `zoomOutRotate`, `blur`, and `hinge`, which takes two seconds and is cut off after one when used as an exit
- **continuous**: `glow`, `float`, `sway`, `breathe`, `pulseShadow`, `spinPulse`, `pendulum`, `progressPulse`
- **other**: `flip3D(name)`, `tilt(name, degrees)`, `morphWidth(name, from, to)`, `typewriter(name, width)`

{#best-practices}

## Best Practices

1. **call Vapor.init() first** - before it, `.build()` does nothing

2. **define animations as constants** - declare animations at file scope, then call `.build()` in your init function

3. **use meaningful names** - animations are registered globally, so use descriptive names like `"modalFadeIn"` instead of `"fade"`

4. **set fill mode** - use `.fill(.forwards)` to keep the final state, otherwise elements snap back

5. **prefer transforms** - `translateX/Y`, `scale`, and `rotate` are gpu-accelerated and perform better than animating `width/height`

6. **keep durations short** - animations over 500ms often feel sluggish. 150-300ms is usually ideal

7. **use appropriate easing** - `.easeOut` for entrances, `.easeIn` for exits, `.easeInOut` for state changes

8. **refer to animations by name** - `.animationEnter()`, `.animationExit()` and `.animation()` take the name given to `Animation.init()`, e.g. `.animationEnter("fadeIn")`

```zig
const Vapor = @import("vapor");
const Animation = Vapor.Animation;
const Row = Vapor.Row;
const Text = Vapor.Text;

// ✅ good - define as constants at file scope
const fadeIn = Animation.init("fadeIn")
    .prop(.opacity, 0, 1)
    .duration(300)
    .fill(.forwards);

const fadeOut = Animation.init("fadeOut")
    .prop(.opacity, 1, 0)
    .duration(200)
    .fill(.forwards);

fn init() void {
    Vapor.init(.{});
    // ✅ build after Vapor.init
    fadeIn.build();
    fadeOut.build();

    Vapor.Page(.{ .route = "/" }, render, null);
}

fn render() void {
    // ✅ refer to the animations by name
    Row()
        .animationEnter("fadeIn")
        .animationExit("fadeOut")
        .children({
            Text("animated content").end();
    });
}
```

```zig
const Animation = Vapor.Animation;

// ❌ bad - building inside render
fn render() void {
    // Too late: the page's animations are written once, after the first render.
    // One that is first built in a later render never plays.
    Animation.init("fade").prop(.opacity, 0, 1).build();
    Row().animation("fade").children({
        Text("content").end();
    });
}
```
