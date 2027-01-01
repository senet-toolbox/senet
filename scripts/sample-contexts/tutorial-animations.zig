// src/routes/Page.zig
const std = @import("std");
const Vapor = @import("vapor");
const Box = Vapor.Box;
const Text = Vapor.Text;
const Button = Vapor.Button;
const Center = Vapor.Center;

// Game state - lives OUTSIDE render()
var board: [9]?bool = .{ null, null, null, null, null, null, null, null, null };
var is_x_turn: bool = true;
var game_over: bool = false;
var winner: ?bool = null; // null = draw, true = X wins, false = O wins
var winning_line: ?[3]usize = null; // the three cells of a win

//SAMPLE

fn render() void {
    Center().height(.percent(100)).background(.hex("#ecf0f1")).children({
        Box().direction(.column).layout(.center).spacing(16).children({
            // Title
            Text("Tic-Tac-Toe").style(&title_style).end();

            // Status message
            renderStatus();

            // Game board
            Box().style(&board_container_style).children({
                renderBoard();
            });

            // Reset button
            Button(resetGame, .{}).style(&reset_button_style).children({
                Text("New Game").end();
            });
        });
    });
}

fn renderBoard() void {
    Box().width(.px(306)).wrap(.wrap).children({
        for (0..9) |i| {
            renderCell(i);
        }
    });
}

fn renderCell(index: usize) void {
    const cell_value = board[index];
    const is_clickable = !game_over and cell_value == null;
    const is_winning = isWinningCell(index);

    // Dynamic background color
    const bg_color: Vapor.Types.Color = if (is_winning)
        if (winner.?) .hex("#fadbd8") else .hex("#d4e6f1")
    else if (is_clickable)
        .hex("#ffffff")
    else
        .hex("#f5f5f5");

    var cell = Button(makeMove, .{index})
        .style(&cell_base)
        .background(bg_color);

    if (is_clickable) {
        cell = cell.hoverBackground(.hex("#e8e8e8")).cursor(.pointer);
    }

    if (is_winning) {
        cell = cell.animation("winPulse");
    }

    cell.children({
        if (cell_value) |is_x| {
            Text(if (is_x) "X" else "O")
                .font(44, 700, if (is_x) .hex("#e74c3c") else .hex("#3498db"))
                .animationEnter("place")
                .end();
        }
    });
}

fn makeMove(index: usize) void {
    // Ignore clicks if game is over or cell is taken
    if (game_over) return;
    if (board[index] != null) return;

    // Make the move
    board[index] = is_x_turn;

    // Check for winner
    if (checkWinner()) |result| {
        game_over = true;
        winner = result.winner;
        winning_line = result.line;
        return;
    }

    // Check for draw
    if (isBoardFull()) {
        game_over = true;
        winner = null;
        return;
    }

    // Switch turns
    is_x_turn = !is_x_turn;
}

const WinResult = struct {
    winner: bool,
    line: [3]usize,
};

fn checkWinner() ?WinResult {
    const patterns = [_][3]usize{
        .{ 0, 1, 2 }, .{ 3, 4, 5 }, .{ 6, 7, 8 }, // Rows
        .{ 0, 3, 6 }, .{ 1, 4, 7 }, .{ 2, 5, 8 }, // Columns
        .{ 0, 4, 8 }, .{ 2, 4, 6 },               // Diagonals
    };

    for (patterns) |pattern| {
        const a = board[pattern[0]];
        const b = board[pattern[1]];
        const c = board[pattern[2]];

        if (a != null and a == b and b == c) {
            return WinResult{
                .winner = a.?,
                .line = pattern,
            };
        }
    }
    return null;
}

fn isBoardFull() bool {
    for (board) |cell| {
        if (cell == null) return false;
    }
    return true;
}

fn isWinningCell(index: usize) bool {
    if (winning_line) |line| {
        return index == line[0] or index == line[1] or index == line[2];
    }
    return false;
}

fn resetGame() void {
    board = .{ null, null, null, null, null, null, null, null, null };
    is_x_turn = true;
    game_over = false;
    winner = null;
    winning_line = null;
}

fn renderStatus() void {
    const message: []const u8 = if (game_over)
        if (winner) |is_x|
            if (is_x) "🎉 X Wins!" else "🎉 O Wins!"
        else
            "🤝 It's a Draw!"
    else if (is_x_turn)
        "X's Turn"
    else
        "O's Turn";

    const color: Vapor.Types.Color = if (game_over and winner != null)
        if (winner.?) .hex("#e74c3c") else .hex("#3498db")
    else
        .hex("#7f8c8d");

    Text(message)
        .font(22, 600, color)
        .margin(.{ .bottom = 8 })
        .end();
}

const title_style = Vapor.Style{
    .visual = .{
        .font_size = 42,
        .font_weight = 700,
        .text_color = .hex("#2c3e50"),
    },
    .margin = .{ .bottom = 10 },
};

const board_container_style = Vapor.Style{
    .visual = .{
        .background = .hex("#34495e"),
        .border = .solid(.all(4), .hex("#2c3e50"), .all(12)),
        .shadow = .card(.hex("#00000033")),
    },
    .padding = .all(8),
};

const cell_base = Vapor.Style{
    .size = .squarePx(90),
    .margin = .all(4),
    .visual = .{
        .border = .solid(.all(1), .hex("#ecf0f1"), .all(4)),
    },
    .layout = .center,
    .transition = .{ .duration = 100 },
};

const reset_button_style = Vapor.Style{
    .padding = .xy(28, 14),
    .visual = .{
        .background = .hex("#27ae60"),
        .font_size = 16,
        .font_weight = 600,
        .text_color = .white,
        .border = .{ .radius = .all(8) },
    },
    .interactive = .{ .hover = .{ .transform = .scale() } },
    .margin = .{ .top = 20 },
};
