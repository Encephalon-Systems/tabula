with Tabula.Texts; use Tabula.Texts;

package body Tabula.Widgets is

   --  Draw with the clip narrowed to Area, then put it back.
   procedure Within_Area (C : in out Canvas; Area : Rect; Draw : not null access procedure) is
      Before : constant Rect := C.Clip;
   begin
      C.Set_Clip (Intersection (Area, Before));
      Draw.all;
      C.Set_Clip (Before);
   end Within_Area;

   --  The Y that centres a line of F in Area.
   function Middle (F : Font; Area : Rect) return Integer is (Area.Y + (Area.Height - F.Line_Height) / 2);

   function Shrunk (R : Rect; By_X, By_Y : Natural) return Rect is
     (if R.Width < 2 * By_X or else R.Height < 2 * By_Y then (R.X, R.Y, 0, 0)
      else (R.X + By_X, R.Y + By_Y, R.Width - 2 * By_X, R.Height - 2 * By_Y));

   procedure Prepare (S : in out Style; Pixels : Positive; Family : String := Tabula.Fonts.Default_Family) is
   begin
      S.Regular.Load (Family, Pixels);
      S.Bold.Load (Family & ":bold", Pixels);
      S.Small.Load (Family & ":bold", Positive'Max (8, Pixels * 4 / 5));
      S.Unit := Positive'Max (1, Pixels / 16);
   end Prepare;

   function Gap (S : Style) return Positive is (Positive'Max (2, S.Regular.Line_Height / 2));
   function Bar_Height (S : Style) return Positive is (S.Regular.Line_Height * 3 / 2);
   function Field_Height (S : Style) return Positive is (S.Regular.Line_Height * 7 / 4);

   procedure Bar (S : in out Style; C : in out Canvas; Area : Rect; Left, Right : String; Strong : Boolean := False) is
      G : constant Positive := Gap (S);
      procedure Paint is
         W    : constant Natural := S.Regular.Width (Right);
         Edge : constant Integer := Area.X + Area.Width - G - W;
      begin
         C.Fill (Area, S.Look.Bar);
         S.Regular.Draw (C, Edge, Middle (S.Regular, Area), Right, S.Look.Ink);
         --  The left text gives way to the right one rather than cross it.
         C.Set_Clip (Intersection (C.Clip, (Area.X, Area.Y, Integer'Max (0, Edge - G - Area.X), Area.Height)));
         if Strong then
            S.Bold.Draw (C, Area.X + G, Middle (S.Bold, Area), Left, S.Look.Ink);
         else
            S.Regular.Draw (C, Area.X + G, Middle (S.Regular, Area), Left, S.Look.Ink);
         end if;
      end Paint;
   begin
      Within_Area (C, Area, Paint'Access);
   end Bar;

   procedure Panel (S : in out Style; C : in out Canvas; Area : Rect; Title : String;
                    Inside : out Rect; Focused : Boolean := False)
   is
      G    : constant Positive := Gap (S);
      Head : constant Natural := S.Small.Line_Height + G;
      procedure Paint is
      begin
         C.Fill (Area, S.Look.Surface);
         C.Frame (Area, (if Focused then S.Look.Accent else S.Look.Line), S.Unit);
         S.Small.Draw (C, Area.X + G, Area.Y + G * 2 / 3, Title, S.Look.Label);
      end Paint;
   begin
      Within_Area (C, Area, Paint'Access);
      Inside := Shrunk (Drop_Top (Area, Natural'Min (Head, Area.Height)), G, G * 2 / 3);
   end Panel;

   function Paragraph (S : in out Style; C : in out Canvas; Area : Rect; Text : String;
                       Paint : Color; First : Positive := 1) return Natural
   is
      Lines : constant Line_Vectors.Vector := Wrap (S.Regular, Text, Positive'Max (1, Area.Width));
      procedure Write is
         Y : Integer := Area.Y;
      begin
         for N in First .. Natural (Lines.Length) loop
            exit when Y >= Area.Y + Area.Height;
            S.Regular.Draw (C, Area.X, Y, Lines (N), Paint);
            Y := Y + S.Regular.Line_Height;
         end loop;
      end Write;
   begin
      Within_Area (C, Area, Write'Access);
      return Natural (Lines.Length);
   end Paragraph;

   procedure Field (S : in out Style; C : in out Canvas; Area : Rect;
                    Input : Fenestra.Widgets.Text_Input; Focused : Boolean; Hint : String := "";
                    Caret_Shown : Boolean := True)
   is
      Text  : constant String := To_String (Input.Value);
      Room  : constant Rect := Shrunk (Area, Gap (S), S.Unit);
      Caret : constant Positive := 2 * S.Unit;

      --  The bytes before the caret: Input.Cursor characters of them.
      function Before return String is
         Left : Natural := Input.Cursor;
      begin
         for I in Text'Range loop
            if Character'Pos (Text (I)) not in 16#80# .. 16#BF# then
               if Left = 0 then
                  return Text (Text'First .. I - 1);
               end if;
               Left := Left - 1;
            end if;
         end loop;
         return Text;
      end Before;

      procedure Paint is
      begin
         C.Fill (Area, S.Look.Surface);
         C.Frame (Area, (if Focused then S.Look.Accent else S.Look.Line), S.Unit);
      end Paint;

      procedure Write is
         At_X : constant Natural := S.Regular.Width (Before);
         Back : constant Natural := Integer'Max (0, At_X + Caret - Room.Width);
         Y    : constant Integer := Middle (S.Regular, Area);
      begin
         if Text = "" then
            S.Regular.Draw (C, Room.X + (if Focused then 2 * Caret else 0), Y, Hint, S.Look.Label);
         else
            S.Regular.Draw (C, Room.X - Back, Y, Text, S.Look.Ink);
         end if;
         if Focused and then Caret_Shown then
            C.Fill ((Room.X + At_X - Back, Integer'Max (0, Y), Caret, S.Regular.Line_Height), S.Look.Accent);
         end if;
      end Write;
   begin
      Within_Area (C, Area, Paint'Access);
      Within_Area (C, Room, Write'Access);
   end Field;

   function Button_Width (S : in out Style; Label : String) return Positive is
     (S.Bold.Width (Label) + 4 * Gap (S));

   procedure Button (S : in out Style; C : in out Canvas; Area : Rect; Label : String; State : Button_State) is
      procedure Paint is
      begin
         C.Fill (Area, (case State is
                           when Idle     => S.Look.Bar,
                           when Hovered  => S.Look.Line,
                           when Pressed  => S.Look.Ground,
                           when Disabled => S.Look.Surface));
         C.Frame (Area, (if State in Hovered | Pressed then S.Look.Accent else S.Look.Line), S.Unit);
         S.Bold.Draw (C, Area.X + (Area.Width - S.Bold.Width (Label)) / 2, Middle (S.Bold, Area), Label,
                      (if State = Disabled then S.Look.Line else S.Look.Ink));
      end Paint;
   begin
      Within_Area (C, Area, Paint'Access);
   end Button;

   procedure Meter (S : in out Style; C : in out Canvas; Area : Rect; Name : String; Part : Float; Value : String) is
      Share : constant Float := Float'Max (0.0, Float'Min (1.0, Part));
      procedure Paint is
         Names  : constant Natural := Area.Width / 5;
         Values : constant Natural := Natural'Max (S.Regular.Width (Value), Area.Width * 3 / 10);
         Long   : constant Natural := Integer'Max (0, Area.Width - Names - Values - Gap (S));
         High   : constant Natural := S.Regular.Line_Height / 2;
         Track  : constant Rect := (Area.X + Names, Area.Y + Integer'Max (0, Area.Height - High) / 2, Long, High);
      begin
         S.Small.Draw (C, Area.X, Middle (S.Small, Area), Name, S.Look.Label);
         C.Fill (Track, S.Look.Bar);
         C.Fill ((Track.X, Track.Y, Natural (Float (Long) * Share), High),
                 (if Share >= 0.9 then S.Look.Hot elsif Share >= 0.7 then S.Look.Warm else S.Look.Good));
         S.Regular.Draw (C, Area.X + Area.Width - S.Regular.Width (Value), Middle (S.Regular, Area), Value, S.Look.Ink);
      end Paint;
   begin
      Within_Area (C, Area, Paint'Access);
   end Meter;

   procedure Scrollbar (S : in out Style; C : in out Canvas; Area : Rect; Total, Shown, First : Natural) is
      procedure Paint is
         Long : constant Natural :=
           Natural'Min (Area.Height, Natural'Max (4 * S.Unit, Natural (Float (Area.Height) * Float (Shown) / Float (Total))));
         Top  : constant Float := Float'Min (1.0, Float (First) / Float (Total - Shown));
      begin
         C.Fill (Area, S.Look.Ground);
         C.Fill ((Area.X, Area.Y + Natural (Float (Area.Height - Long) * Top), Area.Width, Long), S.Look.Line);
      end Paint;
   begin
      if Total > Shown then
         Within_Area (C, Area, Paint'Access);
      end if;
   end Scrollbar;

   function Row_Height (S : Style) return Positive is (S.Regular.Line_Height * 4 / 3);

   --  The first item shown when Selected must be in view.
   function First_Shown (S : Style; Area : Rect; Selected : Natural) return Positive is
     (Integer'Max (1, Selected - Integer'Max (1, Area.Height / Row_Height (S)) + 1));

   procedure List (S : in out Style; C : in out Canvas; Area : Rect; Items : Rows; Selected : Natural) is
      G     : constant Positive := Gap (S);
      High  : constant Positive := Row_Height (S);
      First : constant Positive := First_Shown (S, Area, Selected);
      Names : Natural := 0;
      procedure Paint is
         Y : Integer := Area.Y;
      begin
         for N in Items'First + First - 1 .. Items'Last loop
            exit when Y >= Area.Y + Area.Height;
            declare
               Line : constant Rect := Intersection (Area, (Area.X, Y, Area.Width, High));
               Text : constant Integer := Y + (High - S.Regular.Line_Height) / 2;
               Mine : constant Boolean := N - Items'First + 1 = Selected;
            begin
               if Mine then
                  C.Fill (Line, S.Look.Bar);
                  C.Fill (Take_Left (Line, Natural'Min (Line.Width, 3 * S.Unit)), S.Look.Accent);
               end if;
               S.Bold.Draw (C, Area.X + G, Text, Shorten (S.Bold, To_String (Items (N).Name), Names), S.Look.Ink);
               S.Regular.Draw (C, Area.X + 2 * G + Names, Text,
                               Shorten (S.Regular, To_String (Items (N).About),
                                        Integer'Max (0, Area.Width - 3 * G - Names)),
                               (if Mine then S.Look.Ink else S.Look.Label));
            end;
            Y := Y + High;
         end loop;
      end Paint;
   begin
      for I of Items loop
         Names := Natural'Max (Names, S.Bold.Width (To_String (I.Name)));
      end loop;
      Names := Natural'Min (Names, Area.Width / 2);
      Within_Area (C, Area, Paint'Access);
   end List;

   function Item_At (S : Style; Area : Rect; Count, Selected : Natural; X, Y : Coord) return Natural is
   begin
      if not Contains (Area, X, Y) then
         return 0;
      end if;
      return N : Natural := First_Shown (S, Area, Selected) + (Y - Area.Y) / Row_Height (S) do
         if N > Count then
            N := 0;
         end if;
      end return;
   end Item_At;

   procedure Transcript (S : in out Style; C : in out Canvas; Area : Rect; Items : Exchanges; Back : in out Natural) is
      G     : constant Positive := Gap (S);
      Line  : constant Positive := S.Regular.Line_Height;
      Times : constant Natural := S.Regular.Width ("00:00") + G;
      Names : Natural := 0;
      Bar_W : constant Natural := Natural'Max (4, G / 2);
      Text  : Rect;
      Total : Natural := 0;

      type Line_Lists is array (Items'Range) of Line_Vectors.Vector;
      Broken : Line_Lists;

      procedure Paint is
         Y : Integer := Area.Y - (Total - Area.Height - Back);
      begin
         if Total <= Area.Height then
            Y := Area.Y;
         end if;
         for I in Items'Range loop
            declare
               High : constant Natural := Natural (Broken (I).Length) * Line;
            begin
               if Y + High > Area.Y and then Y < Area.Y + Area.Height then
                  S.Regular.Draw (C, Area.X, Y, Items (I).Time, S.Look.Label);
                  S.Bold.Draw (C, Area.X + Times, Y, To_String (Items (I).Name),
                               (if Items (I).Kind = Reply then S.Look.Accent else S.Look.Label));
                  for N in 1 .. Natural (Broken (I).Length) loop
                     S.Regular.Draw (C, Text.X, Y + (N - 1) * Line, Broken (I) (N),
                                     (case Items (I).Kind is
                                         when User  => S.Look.Ink,
                                         when Reply => S.Look.Emphasis,
                                         when Note  => S.Look.Label));
                  end loop;
               end if;
               Y := Y + High + G / 2;
            end;
         end loop;
      end Paint;
   begin
      if Is_Empty (Area) then
         return;
      end if;
      for I of Items loop
         Names := Natural'Max (Names, S.Bold.Width (To_String (I.Name)));
      end loop;
      Text := Drop_Left (Area, Natural'Min (Area.Width, Times + Names + G));
      Text.Width := Integer'Max (0, Text.Width - Bar_W - G);
      for I in Items'Range loop
         Broken (I) := Wrap (S.Regular, To_String (Items (I).Text), Positive'Max (1, Text.Width));
         Total := Total + Natural (Broken (I).Length) * Line + G / 2;
      end loop;
      Back := Natural'Min (Back, Integer'Max (0, Total - Area.Height));
      Within_Area (C, Area, Paint'Access);
      Scrollbar (S, C, (Area.X + Area.Width - Natural'Min (Bar_W, Area.Width), Area.Y,
                        Natural'Min (Bar_W, Area.Width), Area.Height),
                 Total, Area.Height, Integer'Max (0, Total - Area.Height - Back));
   end Transcript;

end Tabula.Widgets;
