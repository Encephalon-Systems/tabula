--  A conversation in a window. Enter or the button submits, the wheel and
--  Page Up/Down scroll, Ctrl+V pastes, Esc leaves.
--
--    conversation_demo [frames]   leave after so many frames (for a test)
with Ada.Calendar.Formatting;
with Ada.Calendar.Time_Zones;
with Ada.Command_Line;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Demo_Screen;           use Demo_Screen;
with Fenestra.Geometry;     use Fenestra.Geometry;
with Fenestra.Widgets;      use Fenestra.Widgets;
with Tabula.Canvases;
with Tabula.Widgets;        use Tabula.Widgets;
with Tabula.Windows;        use Tabula.Windows;

procedure Conversation_Demo is
   W      : Window;
   C      : Tabula.Canvases.Canvas;
   Look   : Style;
   S      : State;
   Size   : Natural := 0;     --  of the text, in pixels
   Frames : Natural := (if Ada.Command_Line.Argument_Count > 0
                        then Natural'Value (Ada.Command_Line.Argument (1)) else Natural'Last);
   Leave  : Boolean := False;

   function Now return String is
      T : constant String := Ada.Calendar.Formatting.Image
        (Ada.Calendar.Clock, Time_Zone => Ada.Calendar.Time_Zones.Local_Time_Offset);
   begin
      return T (T'First + 11 .. T'First + 15);
   end Now;

   procedure Submit is
      Said : constant String := Take (S.Input);
   begin
      if Said /= "" then
         Add (S, User, Now, "USER", Said);
         Add (S, Reply, Now, "AETERNA", "You entered: " & Said);
      end if;
   end Submit;

   procedure Scroll (By : Integer) is
   begin
      S.Back := Integer'Max (0, S.Back + By);
   end Scroll;

   --  One line has no line feeds: a pasted one becomes a space.
   function One_Line (T : String) return String is
     ([for Ch of T => (if Ch in ASCII.LF | ASCII.CR | ASCII.HT then ' ' else Ch)]);

   procedure Take_In (E : Event) is
   begin
      case E.Kind is
         when Nothing | Redraw => null;
         when Close            => Leave := True;
         when Typed            => Insert (S.Input, To_String (E.Text));
         when Wheel            => Scroll (Integer (E.Up_By * 3.0 * Float (Size)));
         when Pointer_Moved    =>
            if S.Button /= Pressed then
               S.Button := (if Contains (S.Submit, E.X, E.Y) then Hovered else Idle);
            end if;
         when Button_Down =>
            if Contains (S.Submit, E.X, E.Y) then
               S.Button := Pressed;
            end if;
         when Button_Up =>
            if S.Button = Pressed and then Contains (S.Submit, E.X, E.Y) then
               Submit;
            end if;
            S.Button := (if Contains (S.Submit, E.X, E.Y) then Hovered else Idle);
         when Key_Press =>
            case E.Pressed is
               when Enter     => Submit;
               when Escape    => Leave := True;
               when Backspace => Backspace (S.Input);
               when Delete    => Delete (S.Input);
               when Left      => Move_Left (S.Input);
               when Right     => Move_Right (S.Input);
               when Home      => Home (S.Input);
               when End_Key   => End_Of_Line (S.Input);
               when Page_Up   => Scroll (S.Page * 9 / 10);
               when Page_Down => Scroll (-(S.Page * 9 / 10));
               when others    =>
                  if E.Ctrl and then E.Letter = 'v' then
                     Insert (S.Input, One_Line (Clipboard));
                  end if;
            end case;
      end case;
   end Take_In;
begin
   Open (W, "Tabula: a conversation", 1100, 700);
   Fill_With_Sample (S);
   while not Leave and then Frames > 0 loop
      declare
         Wanted : constant Positive := Positive (16.0 * Scale (W));
      begin
         if Wanted /= Size then
            Size := Wanted;
            Prepare (Look, Size);
         end if;
      end;
      Fit (W, C);
      Draw (S, Look, C);
      Show (W, C);
      Frames := Frames - 1;
      --  Wait for one event, then take all that have come, and draw once.
      declare
         E : Event := Next (W, (if Ada.Command_Line.Argument_Count > 0 then 0.05 else 60.0));
      begin
         while E.Kind /= Nothing and then not Leave loop
            Take_In (E);
            E := Next (W, 0.0);
         end loop;
      end;
   end loop;
end Conversation_Demo;
