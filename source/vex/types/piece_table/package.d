module vex.types.piece_table;
package import vex.types.dynamic_array;
import std.typecons : Nullable, nullable;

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

    void insert(size_t position, char c)
    {
    }

    void insert(size_t position, const(char)[] str)
    {
    }

    private:
    Nullable!size_t calculate_piece_index_from_position_in_string(size_t position)
    {
        if (pieces.length == 0) return nullable(0);
        size_t total = 0;
        foreach (i, piece; *pieces) {
            total += piece.size;
            if (position < total) return i.nullable;
        }

        return pieces.length.nullable;
    }

    void shift_pieces_to_right(size_t index, size_t amount)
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

version(unittest) {
    import unit_threaded;

    Piece_Table make_table(Piece[] ps...) {
        auto pieces = Dynamic_Array!Piece.create();
        foreach (p; ps) pieces.push(p);
        return Piece_Table(null, null, pieces);
    }

    @("pos_to_piece_index: single piece, position 0 returns 0")
    unittest {
        auto t = make_table(Piece(0, 5, Buffer.Original));
        scope(exit) t.pieces.destroy();
        t.pos_to_piece_index(0).should == 0;
    }

    @("pos_to_piece_index: single piece, last position returns 0")
    unittest {
        auto t = make_table(Piece(0, 5, Buffer.Original));
        scope(exit) t.pieces.destroy();
        t.pos_to_piece_index(4).should == 0;
    }

    @("pos_to_piece_index: two pieces, position in first returns 0")
    unittest {
        auto t = make_table(Piece(0, 3, Buffer.Original), Piece(3, 4, Buffer.Original));
        scope(exit) t.pieces.destroy();
        t.pos_to_piece_index(1).should == 0;
    }

    @("pos_to_piece_index: two pieces, position in second returns 1")
    unittest {
        auto t = make_table(Piece(0, 3, Buffer.Original), Piece(3, 4, Buffer.Original));
        scope(exit) t.pieces.destroy();
        t.pos_to_piece_index(4).should == 1;
    }

    @("pos_to_piece_index: position at boundary belongs to second piece")
    unittest {
        auto t = make_table(Piece(0, 3, Buffer.Original), Piece(3, 4, Buffer.Original));
        scope(exit) t.pieces.destroy();
        t.pos_to_piece_index(3).should == 1;
    }

    @("pos_to_piece_index: position beyond end clamps to last piece")
    unittest {
        auto t = make_table(Piece(0, 3, Buffer.Original), Piece(3, 4, Buffer.Original));
        scope(exit) t.pieces.destroy();
        t.pos_to_piece_index(999).should == 1;
    }

    @("shift_pieces: length grows by amount")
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
        t.shift_pieces(4, 2);
        t.pieces.length.should == 8;
    }

    @("shift_pieces: elements before index are unchanged")
    unittest {
        auto a = Piece(0, 1, Buffer.Original);
        auto b = Piece(1, 1, Buffer.Original);
        auto e = Piece(4, 1, Buffer.Original);
        auto f = Piece(5, 1, Buffer.Original);
        auto t = make_table(a, b, Piece(2,1,Buffer.Original), Piece(3,1,Buffer.Original), e, f);
        scope(exit) t.pieces.destroy();
        t.shift_pieces(4, 2);
        t.pieces.mut_data[0].should == a;
        t.pieces.mut_data[1].should == b;
    }

    @("shift_pieces: shifted elements appear at correct new positions")
    unittest {
        auto e = Piece(4, 1, Buffer.Original);
        auto f = Piece(5, 1, Buffer.Original);
        auto t = make_table(
            Piece(0,1,Buffer.Original), Piece(1,1,Buffer.Original),
            Piece(2,1,Buffer.Original), Piece(3,1,Buffer.Original),
            e, f,
        );
        scope(exit) t.pieces.destroy();
        t.shift_pieces(4, 2);
        t.pieces.mut_data[6].should == e;
        t.pieces.mut_data[7].should == f;
    }

    @("shift_pieces: shift by 1 at start moves all elements right")
    unittest {
        auto a = Piece(0, 3, Buffer.Original);
        auto b = Piece(3, 4, Buffer.Original);
        auto t = make_table(a, b);
        scope(exit) t.pieces.destroy();
        t.shift_pieces(0, 1);
        t.pieces.length.should == 3;
        t.pieces.mut_data[1].should == a;
        t.pieces.mut_data[2].should == b;
    }
}
