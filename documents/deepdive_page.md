{#new-to-zig}

# New to Zig

The following will be a small introduction to Zig, focused on the basics. This is not a comprehensive guide, but a starting point for those who are new to Zig.
The goal is to get you up and running with Vapor, not make you a master of Zig.

⚠️ **NOTE:** This is directed to those who have some experience in programming, whether that is python, javascript, or other languages. It
also helps if you have some basic understanding of types, control flow, and functions.

If you want to learn more about Zig, you can check out the

1. [Zig Book](https://pedropark99.github.io/zig-book/Chapters/01-zig-weird.html). A book that teaches you Zig by example. 🌟
2. [Zig Documentation](https://ziglang.org/documentation/0.17.0/). The official documentation, for the version Vapor needs.

## Zig Basics

Zig is a general-purpose programming language, designed for robustness, optimality, and maintainability.
It is a compiled language, which means that it is compiled to native machine code, and then executed.

Zig is a statically typed language, which is incredibly helpful in catching bugs at compile time.

We will explore the following concepts:

1. **Zig Types**
2. **Zig Memory**
3. **Basic Zig Control Flow**

### Zig Types

In Zig, there are several types of data, these are all similar to other languages.

A common symbol set you will see in Zig is the square brackets. With a number in them, they are an array: a collection of items of the same type, with a fixed length.
For example, an array of 4 integers is `[4]i32`. We define an array with the number of items it contains, and the type of the items. Without a number, `[]i32`, it is a slice. We will get to those below.

```zig
const numbers = [4]i32{ 1, 2, 3, 4 };
```

Above we have an array of 4 integers, the first item is 1, the second is 2, the third is 3, and the fourth is 4.

We index into an array with the square brackets, the index starts at 0, so the first item is at index 0, the second is at index 1, and so on.

```zig in:deepdive-numbers
const first_number = numbers[0]; // 1
const second_number = numbers[1]; // 2
const third_number = numbers[2]; // 3
const fourth_number = numbers[3]; // 4
```

Zig can also count the items for us, if we write `_` instead of the number:

```zig
const numbers = [_]i32{ 1, 2, 3, 4 };
```

At compile time, Zig will determine the number of items in the array.

The above is a constant array, meaning we cannot modify the values it contains. To do that, we need to use the `var` keyword.

```zig
var numbers = [_]i32{ 1, 2, 3, 4 };
```

Now we can modify the values in the array.

```zig in:deepdive-numbers
numbers[0] = 5;
numbers[1] = 6;
numbers[2] = 7;
numbers[3] = 8;
```

#### Slices

A slice is like a sub-array: a reference to a part of an array. We can create a slice with the `[number..number]` syntax.

```zig
const numbers = [4]i32{ 1, 2, 3, 4 };
const first_three_numbers = numbers[0..3];
```

Just like arrays, we can index into a slice.

```zig in:deepdive-numbers
const first_number = first_three_numbers[0]; // 1
const second_number = first_three_numbers[1]; // 2
const third_number = first_three_numbers[2]; // 3
```

A slice is a pointer to its first item, and a length.

```zig
const numbers = [4]i32{ 1, 2, 3, 4 };
const first_three_numbers = numbers[0..3];

std.log.info("Ptr of first_three_numbers: {*}", .{first_three_numbers.ptr}); // an address
std.log.info("Length of first_three_numbers: {d}", .{first_three_numbers.len}); // 3
```

The `ptr` is like an address, to a house in a neighborhood.

Let's say we wanted to count the total number of houses on a street.

1. We first need to define the starting house.
2. Then we count from the starting house to the end of the street.

In our example above, we have a total of 4 houses, and our first house is at index 0, then we only want to record the first 3 houses.
so we cut or 'slice' the array, to only include the first 3 houses.

- The `ptr` refers to the starting element of the slice.
- The `len` refers to the length of the slice.

In another example, let's say we had 100 houses, and house 1-10 are red, houses 11-20 are blue, houses 21-30 are green, and so on.

We can use a slice to only include the red houses, and then count the number of red houses.

```zig in:deepdive-houses
// `houses` is an array of 100 houses: [100]House
const red_houses = houses[0..10]; // slice of 10 red houses
const blue_houses = houses[10..20]; // slice of 10 blue houses
const green_houses = houses[20..30]; // slice of 10 green houses
```

The `ptr` field of the slice, `blue_houses.ptr`, is the address of the first blue house. The `len` field is the length of the slice, or the number of houses.

We do this in Zig because then we are not copying the data around everywhere. Instead we just grab out the pointer to the start of the slice, and the length of the slice.
Now we can index into the slice.

```zig in:deepdive-houses-slices
const third_blue_house = blue_houses[2]; // the third blue house
const same_house = houses[12]; // the same one, from the big array
```

#### Strings

In Zig, a string is a sequence of characters. The type for one is `[]const u8`.

```zig
// The type is left out, as in JS
const greeting = "Hello World!";

// The type is written down
const hello_world: []const u8 = "Hello World!";
```

Leave the type out only for a `const`. Without it, the type of `greeting` is "a pointer to exactly 12 characters", so a `var` could never hold a longer or shorter string.

The type `[]const u8` is a slice of characters. Essentially, u8 is a byte, it can be any number between 0 and 255. In computer science, we represent the alphabet as a set of numbers,
for example, 'A' is 65, 'B' is 66, 'n' is 110, and so on.

So the above string is technically a row of numbers that represent its characters.

- 'H' is 72
- 'e' is 101
- 'l' is 108
- 'l' is 108
- 'o' is 111

- 'W' is 87
- 'o' is 111
- 'r' is 114
- 'l' is 108
- 'd' is 100
- '!' is 33

Just like arrays, we can index into a string, and take a slice of it.

```zig
const hello_world: []const u8 = "Hello World!";
const first_letter = hello_world[0]; // 'H'
const second_letter = hello_world[1]; // 'e'
const third_letter = hello_world[2]; // 'l'
const fourth_letter = hello_world[3]; // 'l'
const fifth_letter = hello_world[4]; // 'o'

// Slice of the string
const world = hello_world[6..11]; // 'World'
const w = world[0]; // 'W'
```

And since a string is a slice, we can read its pointer and length.

```zig
const hello_world: []const u8 = "Hello World!";
const hello_world_ptr = hello_world.ptr; // the address of its first character
const hello_world_len = hello_world.len; // 12
```

You probably noticed that for strings, we write `[]const u8`, instead of `[]u8`. This is because we do not want to modify the string's individual characters.
If you want a string whose characters you can modify, make it a `var` array of characters.

```zig
var string = [_]u8{ 'H', 'e', 'l', 'l', 'o' };
string[0] = 'H';
string[1] = 'E';
string[2] = 'L';
string[3] = 'L';
string[4] = '!';
```

If you just want to modify the entire string itself, you can do the following:

```zig
var string: []const u8  = "Hello";
string = "Hello World!";
```

#### Structs

A struct is a collection of fields and methods. Just like a class in other languages.

```zig
const House = struct {
    color: []const u8,
    number: i32,

    pub fn forSale(self: *const House) bool {
        return std.mem.eql(u8, self.color, "red");
    }
};
```

Above we have a struct called `House`, it has two fields, a `color` field, and a `number` field.
It also has a method called `forSale`, which returns a boolean value.

Within the method, we have a special standard library function called `std.mem.eql`, which compares two slices, item by item.
In this case, we are comparing two strings. We say that the items are `u8`, since a string is a slice of characters.

The `pub` keyword makes a variable or function public. This means we can access said function outside of the struct. This is useful when we call it from a different file, or from anywhere other than the struct itself.

#### We can create a new House instance with the following:

```zig in:deepdive-house-type
const house = House{
    .color = "red",
    .number = 1234,
};
```

Then we can call the `forSale` method on the instance:

```zig in:deepdive-house
if (house.forSale()) {
    std.log.info("House is for sale!", .{});
}
```

Structs are handy for keeping data and the functions that work on it together.

`std.log.info` is a function that prints a string to the browser's console. The first part is the format string, and the second part is the arguments to be formatted: `{s}` is a string, `{d}` a number.

```zig
std.log.info("Hello {s}!", .{"world"});
```

### To Summarize:

1. _[]const u8_ is a string: a slice of characters.
2. _[4]i32_ is an array of 4 integers, and _[]i32_ a slice: a reference to some integers, and how many there are.
3. _struct_ is like a class or object in other languages, it is a collection of fields and methods.
4. _fn_ is a function.
5. _pub_ makes a function or variable public.
6. _var_ is like a variable in other languages, it is a named value that can be changed.
7. _const_ is like a constant in other languages, it is a named value that cannot be changed.

{#memory}

# Memory

Memory, is a popular topic in programming, some argue it should be compiled away, completely avoided, handled by the programmer, or handled by the program.

In Zig, memory is handled by allocators. The easiest one to live with is the arena, and it is what Vapor uses.

### What is an Arena?

Imagine, you work at a construction site. If you want to build a house, you need to first have a plot of land. This is where the arena comes in.

The arena is like a large piece of land, that is used for building the house. First we add the plumbing, and electrical wiring, this is like allocating memory for an array.
Then we add the foundations, and walls, this is like allocating memory for a string.

Then we finally put the roof on, together all of these pieces make up the house. Just how the struct below is made up of the strings, and the arrays we allocated.

```zig
const House = struct {
    plumbing: []u32,
    electrical_wiring: []u32,
    foundations: []const u8,
    walls: []const u8,
    roof: bool,
};

pub fn buildHouse() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit(); // frees everything below, when the function ends
    const allocator = arena.allocator();

    const house = House{
        .plumbing = try allocator.alloc(u32, 16),
        .electrical_wiring = try allocator.alloc(u32, 16),
        .foundations = "foundations",
        .walls = "walls",
        .roof = true,
    };
    std.log.info("{d} pipes", .{house.plumbing.len}); // 16
}
```

The arena, is a large piece of memory, that we can use slices of. Just like how a large piece of land can be used to build multiple houses.

The usefulness of the arena, is that we can grab various slices of memory, and use them as we please, then when we are done with all of them, we just call `deinit` on the arena.
This will automatically free all the memory that was allocated. We do not need to track what memory we allocated, or how we used it, or when we freed it.

Vapor makes use of this arena pattern. Each render puts its UI in an arena, and compares it with the UI of the render before. Once neither needs an arena any more, it is emptied and used again, so what you allocate for a render lives for two renders.

In a Vapor app you rarely make an arena of your own. There are three to choose from: `.frame` for the current render, `.view` for the page on screen, and `.persist` for as long as the app runs. See [Memory](/docs/vapor/concepts/memory).

### alloc and dynamic arrays

In the above example, we use `alloc` to get memory for our arrays. They live on the heap, until the arena is emptied or freed.
For a type `T`, `alloc` returns `![]T`: a slice of that type, or an error if there is no memory left. The `!` is why we write `try`. For example:

```zig
pub fn count() !void {
    const allocator = Vapor.arena(.persist); // freed only when you free it
    const numbers = try allocator.alloc(i32, 4); // 4 numbers, []i32
    for (numbers, 0..) |*number, i| {
        number.* = @intCast(i); // i is a usize, numbers are i32
    }
}
```

An array from `alloc` keeps its length. For one that grows, use `Vapor.array`:

```zig
pub fn countMore() !void {
    var numbers = Vapor.array(i32, .persist);
    for (0..20) |i| {
        try numbers.append(@intCast(i));
    }
    try numbers.append(100);

    for (numbers.items) |item| {
        std.log.info("{d}", .{item});
    }
}
```

### \* is a pointer

```zig in:deepdive-house-type
pub fn buildHouse() !void {
    const allocator = Vapor.arena(.persist);

    const house: *House = try allocator.create(House);
    house.* = House{
        .color = "red",
        .number = 12,
    };
    std.log.info("{s}", .{house.color}); // red
}
```

This uses the `House` with a `color` and a `number` from before. `create` makes room for one house, and returns its address: a `*House`. This is called a pointer, just like how in real life, we have an address to a house.

The reason that the arena returns a pointer, is the same reason we use addresses in real life. If we wanted to go over to our friend's birthday party, it would be strange to ask her
to move her entire house to our place, so we can attend it. Imagine, if multiple people were attending the party, she would have to move the entire house constantly.

Instead, she gives us an address to the party, so that we can attend it.

Similarly, the arena returns a pointer, so that the house is not copied each time we hand it to a function. We just take an address to the memory, and we "go to it".

### .\* is a dereference

`.*` is the dereference operator, it takes a pointer, and gives the memory it points to. We used it above to put a house at the address: `house.* = ...`.

To read or change one field we do not need it: `house.color` goes to the address by itself.

```zig in:deepdive-house-type
fn repaint(address: *House) void {
    address.color = "blue"; // changes the house at the address

    const copy = address.*; // a second house, with the same color and number
    std.log.info("{s}", .{copy.color}); // blue
}
```

### Error Handling

In the above examples, we have used the `try` keyword to hand errors on. In Zig, errors are values, meaning they can be returned, and they can be handled.

#### Catching Errors

```zig in:deepdive-error
// Use `try` to return the error to whoever called us
const first = try someFunction();

// Use `catch` with a value to go on without the result
const second = someFunction() catch 0;

// Or look at the error first
const third = someFunction() catch |err| {
    std.log.err("Failed: {t}", .{err});
    return;
};
```

`try` only works in a function that can return an error: one whose return type starts with `!`, such as `!void`.

#### Optionals

Values can be optional (might be null):

```zig in:deepdive-optional
var maybe_house: ?House = null;
maybe_house = House{ .color = "red", .number = 12 };

// Check if it exists
if (maybe_house) |house| {
    std.log.info("{s}", .{house.color});
}

// Or provide a default
const house = maybe_house orelse default_house;
```

### Basic Control Flow

#### If statements

```zig in:deepdive-house
if (house.number > 100) {
    std.log.info("High number!", .{});
} else {
    std.log.info("Low number!", .{});
}
```

#### For loops

```zig in:deepdive-numbers
// Only the items
for (numbers) |num| {
    std.log.info("{d}", .{num});
}

// The items, and where they are
for (numbers, 0..) |num, i| {
    std.log.info("{d} is at {d}", .{ num, i });
}
```

#### While loops

```zig
var i: i32 = 0;
while (i < 10) : (i += 1) {
    std.log.info("{d}", .{i});
}
```
