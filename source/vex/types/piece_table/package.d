module vex.types.piece_table;
package import vex.types.dynamic_array;

enum Buffer : ubyte {
    Original,
    Add
}

struct Piece {
    size_t offset;
    size_t size;
    Buffer kind;
}

struct Piece_Table {
    const(char)[] original;
    Dynamic_Array!char* add;
    Dynamic_Array!Piece* pieces;
}

version(unittest) {
    unittest {
    }
}
