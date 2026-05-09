module vex.types.piece_table;
package import vex.types.dynamic_array;

import vex.utils;

version(unittest) {
    import unit_threaded;

    Piece_Table make_table(Piece[] ps...)
    {
        auto pt = Piece_Table.create();
        foreach (p; ps) pt.pieces.push(p);
        return pt;
    }
}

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
    private:
    const(char)[] original;
    Dynamic_Array!char* add;
    Dynamic_Array!Piece* pieces;

    this(const(char)[] c, Dynamic_Array!char* a, Dynamic_Array!Piece* p)
    {
        this.original = c;
        this.add = a;
        this.pieces = p;
    }

    public:
    invariant
    {
        // assert(add !is null);
        assert(pieces !is null);
        // assert(pieces.length >= 1, "piece table must always have at least one piece");
    }

    void insert(size_t position, char c)
    {
    }

    void insert(size_t position, const(char)[] str)
    {
    }

    static Piece_Table create()
    {
        Piece_Table pt;
        pt.original = "";
        pt.add = Dynamic_Array!char.create();
        pt.pieces = Dynamic_Array!Piece.create();
        pt.pieces.push = Piece(
            offset: 0,
            size: 0,
            kind: Buffer.Original
        );
        return pt;
    }

    private:
    size_t calculate_piece_index_from_position_in_string(size_t position)
    in (pieces.length != 0, "empty piece table")
    {
        size_t total = 0;
        foreach (i, piece; *pieces) {
            total += piece.size;
            if (position < total) return i;
        }

        return pieces.length - 1; // clamp to the last element
    }


    void shift_pieces_right(size_t index, size_t amount)
    {
        foreach (_; 0 .. amount) pieces.push(Piece.init);
        auto s = pieces.mut_data;
        for (size_t i = s.length; i > index + amount; i--)
            s[i - 1] = s[i - 1 - amount];
    }

    size_t string_size_for_piece_range(const(Piece)[] range)
    {
        size_t string_lenght;
        foreach (ref piece; range)
            string_lenght += piece.size;

        return string_lenght;
    }
}

// @("eugh")
// unittest {
//     auto t = make_table();
//     scope(exit) t.pieces.destroy();
//     import std.stdio : writeln;
//
//     assert(t);
//     // t.pieces.length.should == 0;
// }

@("calculate_piece_index_from_position_in_string: throws on calling with empty piece table")
unittest {
    auto pieces = Dynamic_Array!Piece.create();
    auto t = Piece_Table(null, null, pieces);
    scope(exit) t.pieces.destroy();
    t.calculate_piece_index_from_position_in_string(0).shouldThrow!Error;
}

@("calculate_piece_index_from_position_in_string: single piece, position 0 returns 0")
unittest {
    auto t = make_table(Piece(0, 5, Buffer.Original));
    scope(exit) t.pieces.destroy();
    t.calculate_piece_index_from_position_in_string(0).should == 0uL;
}

@("calculate_piece_index_from_position_in_string: single piece, last position returns 1")
unittest {
    auto t = make_table(Piece(0, 5, Buffer.Original));
    scope(exit) t.pieces.destroy();
    t.calculate_piece_index_from_position_in_string(4).should == 0;
}

@("calculate_piece_index_from_position_in_string: two pieces, position in first returns 0")
unittest {
    auto t = make_table(Piece(0, 3, Buffer.Original), Piece(3, 4, Buffer.Original));
    scope(exit) t.pieces.destroy();
    t.calculate_piece_index_from_position_in_string(1).should == 0;
}

@("calculate_piece_index_from_position_in_string: two pieces, position in second returns 1")
unittest {
    auto t = make_table(Piece(0, 3, Buffer.Original), Piece(3, 4, Buffer.Original));
    scope(exit) t.pieces.destroy();
    t.calculate_piece_index_from_position_in_string(4).should == 1;
}

@("calculate_piece_index_from_position_in_string: position at boundary belongs to third piece")
unittest {
    auto t = make_table(Piece(0, 3, Buffer.Original), Piece(3, 4, Buffer.Original));
    scope(exit) t.pieces.destroy();
    t.calculate_piece_index_from_position_in_string(3).should == 2;
}

@("calculate_piece_index_from_position_in_string: position beyond end clamps to last piece")
unittest {
    auto t = make_table(Piece(0, 3, Buffer.Original), Piece(3, 4, Buffer.Original));
    scope(exit) t.pieces.destroy();
    t.calculate_piece_index_from_position_in_string(999).should == 1;
}


@("shift_pieces_right: length grows by amount")
unittest {
    auto t = make_table(
        Piece(0, 1, Buffer.Original),
        Piece(1, 1, Buffer.Original),
        Piece(2, 1, Buffer.Original),
        Piece(3, 1, Buffer.Original),
        Piece(4, 1, Buffer.Original),
        Piece(5, 1, Buffer.Original),
    );
    scope(exit) t.pieces.destroy();
    t.shift_pieces_right(4, 2);
    t.pieces.length.should == 9;
}

@("shift_pieces_right: elements before index are unchanged")
unittest {
    auto a = Piece(0, 1, Buffer.Original);
    auto b = Piece(1, 1, Buffer.Original);
    auto e = Piece(4, 1, Buffer.Original);
    auto f = Piece(5, 1, Buffer.Original);
    auto t = make_table(a, b, Piece(2,1,Buffer.Original), Piece(3,1,Buffer.Original), e, f);
    scope(exit) t.pieces.destroy();
    t.shift_pieces_right(4, 2);
    t.pieces.mut_data[0].should == a;
    t.pieces.mut_data[1].should == b;
}

@("shift_pieces_right: shifted elements appear at correct new positions")
unittest {
    auto e = Piece(4, 1, Buffer.Original);
    auto f = Piece(5, 1, Buffer.Original);
    auto t = make_table(
        Piece(0,1,Buffer.Original), Piece(1,1,Buffer.Original),
        Piece(2,1,Buffer.Original), Piece(3,1,Buffer.Original),
        e, f,
    );
    scope(exit) t.pieces.destroy();
    t.shift_pieces_right(4, 2);
    t.pieces.mut_data[6].should == e;
    t.pieces.mut_data[7].should == f;
}

@("shift_pieces_right: shift by 1 at start moves all elements right")
unittest {
    auto a = Piece(0, 3, Buffer.Original);
    auto b = Piece(3, 4, Buffer.Original);
    auto t = make_table(a, b);
    scope(exit) t.pieces.destroy();
    t.shift_pieces_right(0, 1);
    t.pieces.length.should == 3;
    t.pieces.mut_data[1].should == a;
    t.pieces.mut_data[2].should == b;
}
