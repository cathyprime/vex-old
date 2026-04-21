module vex.types.piece_table;
package import vex.types.piece_table.append_array;

enum Buffer : ubyte {
    Original,
    Add
}

struct Piece {
    size_t offset;
    size_t size;
    Buffer kind;
}

struct Add_Buffer {
    Append_Array* array;
    auto opIndex() => array.data;
    auto opIndex(size_t[2] indices) => array.data[indices[0]..indices[1]];
    size_t[2] opSlice(size_t dim: 0)(size_t a, size_t b) => [a, b];

    auto opOpAssign(string op)(char c) if (op == "~") => array.push(c);
    auto opOpAssign(string op)(const(char)[] s) if (op == "~") => array.push(s);

    @property size_t length() => array.length;
    size_t opDollar() => array.length;
}

struct Piece_Table {
    const(char)[] original;
    Add_Buffer add;
    // pieces // can be changed
}

version(unittest) {
    unittest {
    }
}
