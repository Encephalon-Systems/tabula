--  The demo's one screen, apart from its window so that the tests can draw
--  it too.
with Fenestra.Geometry;     use Fenestra.Geometry;
with Fenestra.Widgets;
with Tabula.Canvases;       use Tabula.Canvases;
with Tabula.Widgets;        use Tabula.Widgets;

package Demo_Screen is

   Max_Items : constant := 200;

   type State is record
      Items   : Exchanges (1 .. Max_Items);
      Count   : Natural := 0;
      Input   : Fenestra.Widgets.Text_Input;
      Back    : Natural := 0;
      Button  : Button_State := Idle;
      Submit  : Rect;           --  where the button was drawn
      Page    : Natural := 0;   --  the transcript's height, for scrolling
   end record;

   procedure Add (S : in out State; Kind : Entry_Kind; Time, Name, Text : String);
   procedure Fill_With_Sample (S : in out State);
   procedure Draw (S : in out State; Look : in out Style; C : in out Canvas);

end Demo_Screen;
