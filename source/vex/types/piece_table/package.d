module vex.types.piece_table;
package import vex.types.dynamic_array;

import vex.utils;

version(unittest) {
    import unit_threaded;

    Piece_Table make_table(Piece[] ps...)
    out (pt; pt.original !is null && pt.add !is null && pt.pieces !is null)
    {
        auto pt = Piece_Table.create_empty();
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
        assert(add !is null);
        assert(pieces !is null);
        assert(pieces.length >= 1, "piece table must always have at least one piece");
    }

    version(unittest) static Piece_Table create_empty()
    {
        Piece_Table pt;
        pt.original = "";
        pt.add = Dynamic_Array!char.create();
        pt.pieces = Dynamic_Array!Piece.create();
        return pt;
    }

    static Piece_Table create()
    {
        const(char)[] str = "";
        auto add = Dynamic_Array!char.create();
        auto pieces = Dynamic_Array!Piece.create();
        pieces.push = Piece(
            offset: 0,
            size: 0,
            kind: Buffer.Original
        );
        auto pt = Piece_Table(str, add, pieces);
        return pt;
    }

    void destroy()
    {
        add.destroy();
        pieces.destroy();
    }

    private:
    version(unittest) void ut_destroy()
    {
        if (add !is null) add.destroy();
        if (pieces !is null) pieces.destroy();
    }

    void delete(size_t offset, size_t len)
    in (offset <= string_size_for_piece_range(pieces.data))
    {
        import std.algorithm : min;
        if (len == 0) return;
        size_t total = string_size_for_piece_range(pieces.data);
        if (offset >= total) return;
        len = min(len, total - offset);

        size_t nearest_start_piece_index = calculate_piece_index_from_position_in_string(offset);
        size_t nearest_end_piece_index   = calculate_piece_index_from_position_in_string(offset + len - 1);
        size_t start_piece_size          = string_size_for_piece_range(pieces.data[0..nearest_start_piece_index]);
        size_t trim_start                = offset - start_piece_size;
        size_t end_piece_start           = start_piece_size +
            string_size_for_piece_range(pieces.data[nearest_start_piece_index..nearest_end_piece_index]);
        size_t trim_end                  = (offset + len) - end_piece_start;

        // same piece
        if (nearest_start_piece_index == nearest_end_piece_index) {
            auto p     = pieces.mut_data[nearest_start_piece_index];
            auto right = Piece(p.offset + trim_start + len, p.size - trim_start - len, p.kind);
            if (trim_start == 0 && right.size == 0) {
                shift_pieces!"left"(nearest_start_piece_index + 1, 1);
                return;
            }
            pieces.mut_data[nearest_start_piece_index].size = trim_start;
            if (right.size > 0) {
                shift_pieces!"right"(nearest_start_piece_index + 1, 1);
                pieces.mut_data[nearest_start_piece_index + 1] = right;
            }
            return;
        }

        // trim or remove start piece
        if (trim_start == 0) shift_pieces!"left"(nearest_start_piece_index + 1, 1);
        else pieces.mut_data[nearest_start_piece_index].size = trim_start;

        // adjust end index if start piece was removed
        if (trim_start == 0) nearest_end_piece_index--;

        // trim or remove end piece
        if (trim_end == pieces.mut_data[nearest_end_piece_index].size)
            shift_pieces!"left"(nearest_end_piece_index + 1, 1);
            else {
                pieces.mut_data[nearest_end_piece_index].offset += trim_end;
                pieces.mut_data[nearest_end_piece_index].size   -= trim_end;
            }

        // adjust end index if end piece was removed
        if (trim_end == pieces.mut_data[nearest_end_piece_index].size)
            nearest_end_piece_index--;

        // remove whole pieces in between
        size_t amount = nearest_end_piece_index - nearest_start_piece_index - 1;
        if (amount > 0)
            shift_pieces!"left"(nearest_start_piece_index + 1, amount);
    }

    void insert(size_t position, const(char)[] str)
    {
        if (str.length == 0) return;
        Piece add_new_text;
        add_new_text.kind   = Buffer.Add;
        add_new_text.size   = str.length;
        add_new_text.offset = add.length;
        *add ~= str;

        // appending
        if (position >= string_size_for_piece_range(pieces.data)) {
            *pieces ~= add_new_text;
            return;
        }

        size_t nearest_piece_index = calculate_piece_index_from_position_in_string(position);
        size_t string_size_before = string_size_for_piece_range(pieces.data[0..nearest_piece_index]);
        size_t local_offset = position - string_size_before;

        // on piece edge
        if (local_offset == 0) {
            shift_pieces!"right"(nearest_piece_index, 1);
            pieces.mut_data[nearest_piece_index] = add_new_text;
            return;
        }

        // mid-piece
        shift_pieces!"right"(nearest_piece_index, 2);

        auto original_piece = pieces.mut_data[nearest_piece_index+2];
        auto left  = Piece(original_piece.offset, local_offset, original_piece.kind);
        auto right = Piece(
            original_piece.offset + local_offset,
            original_piece.size - local_offset,
            original_piece.kind
        );

        pieces.mut_data[nearest_piece_index]   = left;
        pieces.mut_data[nearest_piece_index+1] = add_new_text;
        pieces.mut_data[nearest_piece_index+2] = right;
    }

    version(unittest) void inspect_string() const
    {
        import unit_threaded.io : writelnUt;
        char[] result;
        result ~= '"';
        foreach (ref piece; *pieces) {
            auto buf = piece.kind == Buffer.Original ? original : add.data;
            result ~= buf[piece.offset .. piece.offset + piece.size];
        }
        result ~= '"';
        writelnUt(result);
    }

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

    void shift_pieces(string direction)(size_t index, size_t amount)
    in (direction == "left" || direction == "right")
    {
        if (direction == "right") {
            foreach (_; 0 .. amount) pieces.push(Piece.init);
            auto s = pieces.mut_data;
            for (size_t i = s.length; i > index + amount; i--)
                s[i - 1] = s[i - 1 - amount];
            return;
        }

        auto s = pieces.mut_data;
        for (size_t i = index - amount; i + amount < s.length; i++)
            s[i] = s[i + amount];
        pieces.length = pieces.length - amount;
    }

    size_t string_size_for_piece_range(const(Piece)[] range)
    {
        size_t string_length = 0;
        foreach (ref piece; range)
            string_length += piece.size;

        return string_length;
    }
}

@("delete: entire content")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "hello");
    t.delete(0, 5);
    t.pieces.length.should == 0;
}

@("delete: from start")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "hello world");
    t.delete(0, 6);
    t.string_size_for_piece_range(t.pieces.data).should == 5;
}

@("delete: from end")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "hello world");
    t.delete(5, 11);
    t.string_size_for_piece_range(t.pieces.data).should == 5;
}

@("delete: mid-piece splits into two")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "hello world");
    t.delete(2, 7);
    t.string_size_for_piece_range(t.pieces.data).should == 4;
    t.inspect_string();
}

@("delete: spanning multiple pieces")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "hello");
    t.insert(5, " world");
    t.delete(3, 7); // "held" is remaining
    t.string_size_for_piece_range(t.pieces.data).should == 4;
    t.inspect_string();
}

@("delete: single character")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "hello");
    t.delete(2, 1);
    t.string_size_for_piece_range(t.pieces.data).should == 4;
}

@("insert: at start prepends")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "world");
    t.insert(0, "hello ");
    t.pieces.length.should == 2; // "world" + "hello "
    t.pieces.mut_data[0].should == Piece(5, 6, Buffer.Add); // "hello "
    t.pieces.mut_data[1].should == Piece(0, 5, Buffer.Add); // "world"
}

@("insert: at end appends")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "hello");
    t.insert(5, " world");
    t.pieces.length.should == 2; //"hello" + " world"
    t.pieces.mut_data[0].should == Piece(0, 5, Buffer.Add);
    t.pieces.mut_data[1].should == Piece(5, 6, Buffer.Add);
}

@("insert: mid-piece splits correctly")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "helloworld");
    t.insert(5, " ");
    t.pieces.length.should == 3; //left + " " + right
    t.pieces.mut_data[0].should == Piece(0, 5, Buffer.Add);  // "hello"
    t.pieces.mut_data[1].should == Piece(10, 1, Buffer.Add); // " "
    t.pieces.mut_data[2].should == Piece(5, 5, Buffer.Add);  // "world"
    t.inspect_string();
}

@("insert: at piece boundary does not split")
unittest {
    auto t = Piece_Table.create_empty();
    scope(exit) t.ut_destroy();
    t.insert(0, "hello");
    t.insert(5, " world");
    t.insert(5, " beautiful");
    t.pieces.length.should == 3; // "hello" + " beautiful" + " world"
    t.pieces.mut_data[0].should == Piece(0, 5, Buffer.Add);
    t.pieces.mut_data[1].should == Piece(11, 10, Buffer.Add); // " beautiful"
    t.pieces.mut_data[2].should == Piece(5, 6, Buffer.Add);
    t.inspect_string();
}

@("insert: empty string is no-op")
unittest {
    auto t = Piece_Table.create();
    scope(exit) t.ut_destroy();
    t.insert(0, "hello");
    auto len = t.pieces.length;
    t.insert(2, "");
    t.pieces.length.should == len;
    t.pieces.mut_data[1].should == Piece(0, 5, Buffer.Add);
}

@("insert: single character")
unittest {
    auto t = Piece_Table.create();
    scope(exit) t.ut_destroy();
    t.insert(0, "hllo");
    t.insert(1, "e");
    t.pieces.length.should == 4; // sentinel + "h" + "e" + "llo"
    t.pieces.mut_data[1].should == Piece(0, 1, Buffer.Add);  // "h"
    t.pieces.mut_data[2].should == Piece(4, 1, Buffer.Add);  // "e"
    t.pieces.mut_data[3].should == Piece(1, 3, Buffer.Add);  // "llo"
}

@("insert: consecutive inserts at same position")
unittest {
    auto t = Piece_Table.create();
    scope(exit) t.ut_destroy();
    t.insert(0, "c");
    t.insert(0, "b");
    t.insert(0, "a");
    t.pieces.length.should == 4; // sentinel + "a" + "b" + "c"
    t.pieces.mut_data[1].should == Piece(2, 1, Buffer.Add); // "a"
    t.pieces.mut_data[2].should == Piece(1, 1, Buffer.Add); // "b"
    t.pieces.mut_data[3].should == Piece(0, 1, Buffer.Add); // "c"
}

@("calculate_piece_index_from_position_in_string: throws on calling with empty piece table")
unittest {
    auto t = make_table();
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
    t.calculate_piece_index_from_position_in_string(3).should == 1;
}

@("calculate_piece_index_from_position_in_string: position beyond end clamps to last piece")
unittest {
    auto t = make_table(Piece(0, 3, Buffer.Original), Piece(3, 4, Buffer.Original));
    scope(exit) t.pieces.destroy();
    t.calculate_piece_index_from_position_in_string(999).should == 1;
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
    t.shift_pieces!"right"(4, 2);
    t.pieces.length.should == 8;
}

@("shift_pieces: elements before index are unchanged")
unittest {
    auto a = Piece(0, 1, Buffer.Original);
    auto b = Piece(1, 1, Buffer.Original);
    auto e = Piece(4, 1, Buffer.Original);
    auto f = Piece(5, 1, Buffer.Original);
    auto t = make_table(a, b, Piece(2, 1, Buffer.Original), Piece(3, 1, Buffer.Original), e, f);
    scope(exit) t.pieces.destroy();
    t.shift_pieces!"right"(4, 2);
    t.pieces.mut_data[0].should == a;
    t.pieces.mut_data[1].should == b;
}

@("shift_pieces: shifted elements appear at correct new positions")
unittest {
    auto e = Piece(4, 1, Buffer.Original);
    auto f = Piece(5, 1, Buffer.Original);
    auto t = make_table(
        Piece(0,1,Buffer.Original), Piece(1, 1, Buffer.Original),
        Piece(2,1,Buffer.Original), Piece(3, 1, Buffer.Original),
        e, f,
    );
    scope(exit) t.pieces.destroy();
    t.shift_pieces!"right"(4, 2);
    t.pieces.mut_data[6].should == e;
    t.pieces.mut_data[7].should == f;
}

@("shift_pieces: shift by 1 at start moves all elements right")
unittest {
    auto a = Piece(0, 3, Buffer.Original);
    auto b = Piece(3, 4, Buffer.Original);
    auto t = make_table(a, b);
    scope(exit) t.pieces.destroy();
    t.shift_pieces!"right"(0, 1);
    t.pieces.length.should == 3;
    t.pieces.mut_data[1].should == a;
    t.pieces.mut_data[2].should == b;
}

@("shift_pieces: left shrinks length by amount")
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
    t.shift_pieces!"left"(2, 2);
    t.pieces.length.should == 4;
}

@("shift_pieces: left elements after removed range shift into correct positions")
unittest {
    auto d = Piece(4, 1, Buffer.Original);
    auto e = Piece(5, 1, Buffer.Original);
    auto t = make_table(
        Piece(0, 1, Buffer.Original), // 0
        Piece(1, 1, Buffer.Original), // 1
        Piece(2, 1, Buffer.Original), // 2
        d,                            // 3
        e,                            // 4
    );
    scope(exit) t.pieces.destroy();
    t.shift_pieces!"left"(2, 2);
    t.pieces.mut_data[1].should == d;
    t.pieces.mut_data[2].should == e;
}

@("shift_pieces: left shift by 1 at start removes first element")
unittest {
    auto a = Piece(0, 3, Buffer.Original);
    auto b = Piece(3, 4, Buffer.Original);
    auto t = make_table(a, b);
    scope(exit) t.pieces.destroy();
    t.shift_pieces!"left"(1, 1);
    t.pieces.length.should == 1;
    t.pieces.mut_data[0].should == b;
}
