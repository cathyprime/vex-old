module vex.types.piece_table;
package import vex.types.piece_table.mem;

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
}

struct Piece_Table {
    const(char)[] original;
    // original buffer // never changing
    // add buffer // only grows
    // pieces // can be changed
}

version(unittest) {
    unittest {
    }
}
