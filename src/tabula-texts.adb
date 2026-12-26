package body Tabula.Texts is

   function Wrap (F : in out Font; S : String; Width : Positive) return Line_Vectors.Vector is
      Lines : Line_Vectors.Vector;

      --  The end of the UTF-8 character that starts at I.
      function Char_End (I : Positive) return Positive is
         E : Positive := I;
      begin
         while E < S'Last and then Character'Pos (S (E + 1)) in 16#80# .. 16#BF# loop
            E := E + 1;
         end loop;
         return E;
      end Char_End;

      procedure Paragraph (First, Last : Integer) is
         Start : Integer := First;    --  of the line
         Break : Integer := 0;        --  the last space on it; 0 for none
         I     : Integer := First;
         Used  : Natural := 0;
      begin
         while I <= Last loop
            declare
               E : constant Integer := Integer'Min (Char_End (I), Last);
               W : constant Natural := F.Width (S (I .. E));
            begin
               if S (I) = ' ' then
                  Break := I;
                  Used := Used + W;
                  I := E + 1;
               elsif Used + W <= Width or else I = Start then
                  Used := Used + W;
                  I := E + 1;
               elsif Break > Start then
                  Lines.Append (S (Start .. Break - 1));
                  Start := Break + 1;
                  Break := 0;
                  Used := F.Width (S (Start .. I - 1));
               else
                  Lines.Append (S (Start .. I - 1));
                  Start := I;
                  Break := 0;
                  Used := 0;
               end if;
            end;
         end loop;
         Lines.Append (S (Start .. Last));
      end Paragraph;

      From : Integer := S'First;
   begin
      for I in S'Range loop
         if S (I) = ASCII.LF then
            Paragraph (From, I - 1);
            From := I + 1;
         end if;
      end loop;
      Paragraph (From, S'Last);
      return Lines;
   end Wrap;

   function Shorten (F : in out Font; S : String; Width : Natural) return String is
      Dots : constant String := "…";
      Room : constant Integer := Width - F.Width (Dots);
      Used : Natural := 0;
      I    : Positive := S'First;
   begin
      if F.Width (S) <= Width then
         return S;
      end if;
      while I <= S'Last loop
         declare
            E : Positive := I;
         begin
            while E < S'Last and then Character'Pos (S (E + 1)) in 16#80# .. 16#BF# loop
               E := E + 1;
            end loop;
            Used := Used + F.Width (S (I .. E));
            exit when Used > Room;
            I := E + 1;
         end;
      end loop;
      return S (S'First .. I - 1) & Dots;
   end Shorten;

end Tabula.Texts;
