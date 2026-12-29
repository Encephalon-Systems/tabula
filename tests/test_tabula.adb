--  Tabula without a screen: pictures are drawn into a canvas and read
--  back. With a folder as argument, the demo's screen is saved there too.
with Ada.Command_Line;      use Ada.Command_Line;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;
with Demo_Screen;
with Fenestra.Geometry;     use Fenestra.Geometry;
with Fenestra.Widgets;
with Tabula;                use Tabula;
with Tabula.Canvases;       use Tabula.Canvases;
with Tabula.Fonts;          use Tabula.Fonts;
with Tabula.Texts;          use Tabula.Texts;
with Tabula.Widgets;        use Tabula.Widgets;

procedure Test_Tabula is
   Passed, Failed : Natural := 0;

   procedure Check (Right : Boolean; What : String) is
   begin
      if Right then
         Passed := Passed + 1;
      else
         Failed := Failed + 1;
         Put_Line ("FAILED: " & What);
      end if;
   end Check;

   Red   : constant Color := (200, 0, 0);
   White : constant Color := (255, 255, 255);
   Black : constant Color := (0, 0, 0);

   --  How many pixels of R are not Ground.
   function Marked (C : Canvas; R : Rect; Ground : Color) return Natural is
      N : Natural := 0;
   begin
      for Y in R.Y .. R.Y + R.Height - 1 loop
         for X in R.X .. R.X + R.Width - 1 loop
            N := N + Boolean'Pos (C.Pixel (X, Y) /= Ground);
         end loop;
      end loop;
      return N;
   end Marked;

   procedure Canvas_Tests is
      C : Canvas;
   begin
      C.Resize (20, 10);
      C.Clear (White);
      C.Fill ((5, 2, 4, 3), Red);
      Check (Marked (C, C.Bounds, White) = 12, "a fill covers its rectangle, no more");
      Check (C.Pixel (5, 2) = Red and then C.Pixel (8, 4) = Red and then C.Pixel (9, 4) = White, "a fill's corners");
      C.Clear (White);
      C.Fill ((15, 8, 100, 100), Red);
      Check (Marked (C, C.Bounds, White) = 10, "a fill is cut to the canvas");
      C.Clear (White);
      C.Set_Clip ((0, 0, 3, 3));
      C.Fill (C.Bounds, Red);
      C.Blend (10, 5, Red, 255);
      Check (Marked (C, C.Bounds, White) = 9, "a fill and a blend are cut to the clip");
      C.Set_Clip ((50, 50, 5, 5));
      C.Fill (C.Bounds, Black);
      Check (Marked (C, C.Bounds, White) = 9, "a clip outside the canvas lets nothing through");
      C.Set_Clip (C.Bounds);
      C.Clear (White);
      C.Frame ((0, 0, 10, 10), Red, 2);
      Check (Marked (C, C.Bounds, White) = 64, "a frame of two is drawn inside its rectangle");
      C.Clear (Black);
      C.Blend (1, 1, White, 128);
      C.Blend (-1, 3, White, 255);
      C.Blend (3, 99_999, White, 255);
      Check (C.Pixel (1, 1) = (128, 128, 128), "a blend by half");
      Check (Marked (C, C.Bounds, Black) = 1, "a blend outside is nothing");
      C.Resize (0, 0);
      C.Clear (White);
      Check (Is_Empty (C.Bounds), "an empty canvas can be drawn on");
   end Canvas_Tests;

   procedure Theme_Tests is
      T : Theme renames Institutional;
      type Pair is record
         Text, Under : Color;
      end record;
      Pairs : constant array (Positive range <>) of Pair :=
        [(T.Ink, T.Ground), (T.Ink, T.Surface), (T.Ink, T.Bar), (T.Label, T.Surface), (T.Label, T.Ground),
         (T.Accent, T.Surface), (T.Emphasis, T.Surface)];
   begin
      Check (abs (Contrast (Black, White) - 21.0) < 0.01, "black on white is 21 to 1");
      for P in Pairs'Range loop
         Check (Contrast (Pairs (P).Text, Pairs (P).Under) >= 4.5, "text can be read, pair" & P'Image);
      end loop;
   end Theme_Tests;

   procedure Text_Tests is
      F : Font;
      C : Canvas;

      function Joined (S : String; Width : Positive) return String is
         R : Unbounded_String;
      begin
         for L of Wrap (F, S, Width) loop
            Append (R, L & "|");
         end loop;
         return To_String (R);
      end Joined;
   begin
      F.Load (Tabula.Fonts.Default_Family, 16);
      Check (F.Ascent in 10 .. 24 and then F.Line_Height in 16 .. 32, "a font of 16 has lines of about that");
      Check (F.Width ("") = 0 and then F.Width ("iii") < F.Width ("WWW"), "widths are the font's own");
      Check (F.Width ("ab") = F.Width ("a") + F.Width ("b"), "widths add up");
      C.Resize (200, 40);
      C.Clear (Black);
      F.Draw (C, 10, 5, "Hé✓", White);
      Check (Marked (C, C.Bounds, Black) > 40, "text leaves ink");
      Check (Marked (C, (0, 0, 9, 40), Black) = 0, "and none before where it starts");
      Check (Marked (C, (0, 5 + F.Line_Height, 200, 40 - 5 - F.Line_Height), Black) = 0, "and none below its line");
      Check (F.Width ("✓") > 0, "a character the font lacks comes from the other");
      F.Draw (C, -30, -8, "cut on two sides", White);
      F.Draw (C, 0, 0, Character'Val (16#FF#) & Character'Val (16#C3#), White);
      Check (True, "text over the edge, and bytes that are not UTF-8, are drawn");

      Check (Joined ("", 100) = "|", "no text is one empty line");
      Check (Joined ("one two", 1000) = "one two|", "what fits is not broken");
      Check (Joined ("one two", F.Width ("one t")) = "one|two|", "a break is at the space, which goes");
      Check (Joined ("a" & ASCII.LF & ASCII.LF & "b", 1000) = "a||b|", "line feeds break, empty lines stay");
      Check (Joined ("one two three", F.Width ("one two")) = "one two|three|", "a line is filled before it breaks");
      Check (Joined ("aaaa", F.Width ("aa")) = "aa|aa|", "a word too wide is broken inside");
      Check (Joined ("éé", 1) = "é|é|", "never inside a character");
      Check (Shorten (F, "short", 1000) = "short", "what fits is not shortened");
      Check (F.Width (Shorten (F, "éééééééééé", 50)) <= 50, "what does not fits then");
      Check (Shorten (F, "abc", 0) = "…", "down to the dots alone");
      for L of Wrap (F, "The quick brown fox jumps over the lazy dog, again and again.", 90) loop
         Check (F.Width (L) <= 90, "no line is wider than asked: " & L);
      end loop;
   end Text_Tests;

   procedure Widget_Tests is
      S      : Style;
      C      : Canvas;
      Inside : Rect;
      Area   : constant Rect := (40, 30, 200, 100);
      Input  : Fenestra.Widgets.Text_Input;
      Lines  : Natural;

      --  Nothing drawn outside Area.
      procedure Stays_In (What : String) is
         In_Area : constant Natural := Marked (C, Area, Red);
      begin
         Check (In_Area > 0, What & " draws something");
         Check (Marked (C, C.Bounds, Red) = In_Area, What & " stays in its area");
         Check (C.Clip = C.Bounds, What & " puts the clip back");
         C.Clear (Red);
      end Stays_In;

      Long : constant String := "a text much too long for the little room there is for it here, whatever it may say";
   begin
      Prepare (S, 16);
      C.Resize (300, 200);
      C.Clear (Red);
      Bar (S, C, Area, Long, Long);
      Stays_In ("a bar");
      Panel (S, C, Area, Long, Inside);
      Stays_In ("a panel");
      Check (not Is_Empty (Inside) and then Within (Inside, Area), "a panel leaves room inside");
      Lines := Paragraph (S, C, Area, Long & Long & Long & Long, White);
      Stays_In ("a paragraph");
      Check (Lines > 4, "a paragraph says how many lines it takes");
      Fenestra.Widgets.Insert (Input, Long);
      Tabula.Widgets.Field (S, C, Area, Input, Focused => True);
      Stays_In ("a field");
      for B in Button_State loop
         Button (S, C, Area, Long, B);
         Stays_In ("a button, " & B'Image);
      end loop;
      Meter (S, C, Area, "CPU", 7.0, "700%");
      Stays_In ("a meter past its end");
      Scrollbar (S, C, Area, 100, 10, 1_000);
      Stays_In ("a scrollbar past its end");
      Scrollbar (S, C, Area, 5, 10, 0);
      Check (Marked (C, C.Bounds, Red) = 0, "no scrollbar where all is shown");

      declare
         Items : constant Rows (1 .. 20) := [others => (To_Unbounded_String (Long), To_Unbounded_String (Long))];
      begin
         List (S, C, Area, Items, 20);
         Stays_In ("a list");
         Check (Item_At (S, Area, 20, 1, Area.X, Area.Y) = 1, "the first row is at the top");
         Check (Item_At (S, Area, 20, 20, Area.X, Area.Y + (Area.Height / Row_Height (S)) * Row_Height (S) - 1) = 20,
                "scrolled to the last, the last is at the bottom");
         Check (Item_At (S, Area, 20, 1, Area.X - 1, Area.Y) = 0, "no row outside the list");
         Check (Item_At (S, Area, 1, 1, Area.X, Area.Y + Row_Height (S)) = 0, "no row past the last");
      end;

      --  The caret of a long line is in view, at its end and at its start.
      declare
         function Caret_Shown return Boolean is
           (for some X in Area.X + 3 .. Area.X + Area.Width - 4 =>
              C.Pixel (X, Area.Y + Area.Height / 2) = S.Look.Accent);
      begin
         Tabula.Widgets.Field (S, C, Area, Input, Focused => True);
         Check (Caret_Shown, "the caret shows at the end of a long line");
         Fenestra.Widgets.Home (Input);
         Tabula.Widgets.Field (S, C, Area, Input, Focused => True);
         Check (Caret_Shown, "and at its start");
         Tabula.Widgets.Field (S, C, Area, Input, Focused => False);
         Check (not Caret_Shown, "and not without the focus");
         C.Clear (Red);
      end;

      declare
         Items : Exchanges (1 .. 30);
         Back  : Natural := 0;
         None  : Exchanges (1 .. 0);
         Seen  : Natural;
      begin
         for I of Items loop
            I := (User, "12:00", To_Unbounded_String ("USER"), To_Unbounded_String (Long));
         end loop;
         Transcript (S, C, Area, Items, Back);
         Stays_In ("a transcript");
         Check (Back = 0, "a transcript stays at its end");
         Back := 1_000_000;
         Transcript (S, C, Area, Items, Back);
         Seen := Back;
         Check (Seen in 1 .. 100_000, "scrolling stops at the beginning");
         C.Clear (Red);
         Transcript (S, C, Area, None, Back);
         Check (Back = 0, "an empty transcript has nothing to scroll");
      end;

      --  Any area at all, down to nothing.
      for W in 0 .. 40 loop
         declare
            Small : constant Rect := (10, 10, W, W * 2 / 3);
            Back  : Natural := 3;
            Items : constant Exchanges := [1 => (Reply, "12:00", To_Unbounded_String ("A"), To_Unbounded_String (Long))];
         begin
            Bar (S, C, Small, "left", "right");
            Panel (S, C, Small, "TITLE", Inside);
            Lines := Paragraph (S, C, Inside, Long, White);
            Tabula.Widgets.Field (S, C, Small, Input, True);
            Button (S, C, Small, "Yes", Idle);
            Meter (S, C, Small, "CPU", 0.5, "50%");
            Scrollbar (S, C, Small, 10, 5, 2);
            List (S, C, Small, [1 .. 9 => (To_Unbounded_String (Long), To_Unbounded_String (Long))], 7);
            Transcript (S, C, Small, Items, Back);
         end;
      end loop;
      Check (True, "every widget takes any small area");
   end Widget_Tests;

   procedure Screen_Tests is
      type Shot is record
         Width, Height, Text : Positive;
      end record;
      Shots : constant array (Positive range <>) of Shot :=
        [(1100, 700, 16), (480, 320, 16), (2200, 1400, 32), (60, 40, 16)];
   begin
      for N in Shots'Range loop
         declare
            S : Demo_Screen.State;
            L : Style;
            C : Canvas;
         begin
            Prepare (L, Shots (N).Text);
            C.Resize (Shots (N).Width, Shots (N).Height);
            Demo_Screen.Fill_With_Sample (S);
            Demo_Screen.Draw (S, L, C);
            Check (Marked (C, C.Bounds, L.Look.Ground) > 0, "the demo's screen, size" & N'Image);
            if Argument_Count > 0 then
               C.Save (Argument (1) & "/screen" & Character'Val (48 + N) & ".ppm");
            end if;
         end;
      end loop;
   end Screen_Tests;
   --  A picture of pixels: opaque, half and clear, cut to the clip.
   procedure Pixel_Tests is
      C : Canvas;
      --  Two by two: red opaque, green half, blue clear, white opaque.
      Picture : constant Coverage :=
        [200, 0, 0, 255,   0, 200, 0, 128,
         0, 0, 200, 0,     255, 255, 255, 255];
   begin
      C.Resize (6, 4);
      C.Clear (Black);
      C.Blend_Pixels (1, 1, 2, 2, Picture);
      Check (C.Pixel (1, 1) = Red, "an opaque pixel is its own colour");
      Check (C.Pixel (2, 1) = (0, 100, 0), "a half-clear pixel is mixed with what is under it");
      Check (C.Pixel (1, 2) = Black, "a clear pixel leaves what is under it");
      Check (C.Pixel (2, 2) = White and then Marked (C, C.Bounds, Black) = 3, "the picture covers its place, no more");
      C.Clear (Black);
      C.Set_Clip ((2, 0, 4, 4));
      C.Blend_Pixels (1, 1, 2, 2, Picture);
      Check (C.Pixel (1, 1) = Black and then C.Pixel (2, 2) = White, "a picture is cut to the clip");
      C.Set_Clip (C.Bounds);
      C.Clear (Black);
      C.Blend_Pixels (-1, -1, 2, 2, Picture);
      Check (C.Pixel (0, 0) = White and then Marked (C, C.Bounds, Black) = 1, "a picture is cut to the canvas");
   end Pixel_Tests;
begin
   Canvas_Tests;
   Pixel_Tests;
   Theme_Tests;
   Text_Tests;
   Widget_Tests;
   Screen_Tests;
   Put_Line ("tabula:" & Passed'Image & " passed," & Failed'Image & " failed");
   Set_Exit_Status (if Failed = 0 then Success else Failure);
end Test_Tabula;
