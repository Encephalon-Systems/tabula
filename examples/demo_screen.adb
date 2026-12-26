with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Fenestra.Layout; use Fenestra.Layout;

package body Demo_Screen is

   procedure Add (S : in out State; Kind : Entry_Kind; Time, Name, Text : String) is
      New_One : constant Exchange := (Kind, Time, To_Unbounded_String (Name), To_Unbounded_String (Text));
   begin
      if S.Count = Max_Items then
         S.Items (1 .. Max_Items - 1) := S.Items (2 .. Max_Items);
         S.Items (Max_Items) := New_One;
      else
         S.Count := S.Count + 1;
         S.Items (S.Count) := New_One;
      end if;
      S.Back := 0;
   end Add;

   procedure Fill_With_Sample (S : in out State) is
   begin
      Add (S, Note, "15:44", "", "A sample conversation. What you enter is only repeated.");
      Add (S, User, "15:44", "USER", "What does a koala eat?");
      Add (S, Reply, "15:44", "AETERNA", "A koala eats eucalyptus leaves.");
      Add (S, User, "15:45", "USER", "Is a koala a bear?");
      Add (S, Reply, "15:45", "AETERNA",
           "No. A koala is a marsupial, and a bear is a placental mammal; nothing is both. "
           & "It was called a bear because it looks like one.");
      Add (S, Note, "15:46", "", "✓ Conversation saved.");
   end Fill_With_Sample;

   procedure Draw (S : in out State; Look : in out Style; C : in out Canvas) is
      G    : constant Positive := Gap (Look);
      Rows : constant Rect_Array := Split
        (C.Bounds, Vertical,
         [Length (Bar_Height (Look)), Length (G), Fill, Length (G), Length (Field_Height (Look)), Length (G),
          Length (Bar_Height (Look))]);
      Wide : constant Boolean := C.Bounds.Width >= 50 * G;   --  room for the side panel
      Side : constant Natural := (if Wide then 26 * G else 0);
      Cols : constant Rect_Array := Split
        (Rows (3), Horizontal, [Length (G), Fill, Length (if Wide then G else 0), Length (Side), Length (G)]);
      Foot : constant Rect_Array := Split
        (Rows (5), Horizontal, [Length (G), Fill, Length (G), Length (Button_Width (Look, "Submit")), Length (G)]);
      Inside : Rect;
   begin
      C.Clear (Look.Look.Ground);
      Bar (Look, C, Rows (1), "ETERNITY EDITION  |  AETERNA", "26 December 2026", Strong => True);
      Panel (Look, C, Cols (2), "TRANSCRIPT", Inside);
      S.Page := Inside.Height;
      Transcript (Look, C, Inside, S.Items (1 .. S.Count), S.Back);
      if Wide then
         Panel (Look, C, Cols (4), "HARDWARE", Inside);
         declare
            Line : constant Positive := Bar_Height (Look);
            R    : constant Rect_Array := Split (Inside, Vertical, [Length (Line), Length (Line), Length (Line), Fill]);
         begin
            Meter (Look, C, R (1), "CPU", 0.12, "12%");
            Meter (Look, C, R (2), "MEM", 0.74, "46.4 of 62.7 GB");
            Meter (Look, C, R (3), "VRAM", 0.99, "15.9 of 16.0 GB");
         end;
      end if;
      Field (Look, C, Foot (2), S.Input, Focused => True, Hint => "Enter a message");
      Button (Look, C, Foot (4), "Submit", S.Button);
      S.Submit := Foot (4);
      Bar (Look, C, Rows (7), "Ready", "Enter Submit    Page Up/Down Scroll    Esc Exit");
   end Draw;

end Demo_Screen;
