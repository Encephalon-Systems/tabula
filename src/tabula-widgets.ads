--  Widgets. As in Fenestra each draws itself into an area, cut to it, and
--  keeps nothing between frames: what is typed, chosen or scrolled is the
--  caller's. Sizes come from the font, so everything grows with it.
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Fenestra.Geometry;     use Fenestra.Geometry;
with Fenestra.Widgets;
with Tabula.Canvases;       use Tabula.Canvases;
with Tabula.Fonts;          use Tabula.Fonts;

package Tabula.Widgets is

   --  What every widget draws with.
   type Style is limited record
      Look    : Theme := Institutional;
      Regular : Font;
      Bold    : Font;
      Small   : Font;      --  bold and smaller, for labels in capitals
      Unit    : Positive := 1;   --  the width of a thin line
   end record;

   --  Load the fonts for text of Pixels, and the lines to go with it.
   procedure Prepare (S : in out Style; Pixels : Positive; Family : String := Tabula.Fonts.Default_Family);

   function Gap (S : Style) return Positive;          --  the space around things
   function Bar_Height (S : Style) return Positive;   --  a title or status bar
   function Field_Height (S : Style) return Positive;

   --  A navy band, with text at its left and its right.
   procedure Bar (S : in out Style; C : in out Canvas; Area : Rect; Left, Right : String; Strong : Boolean := False)
   with Pre => Valid (Area);

   --  A bordered surface under a small title in capitals. Inside is what
   --  is left for its contents. Focused gives it the accent's border.
   procedure Panel (S : in out Style; C : in out Canvas; Area : Rect; Title : String;
                    Inside : out Rect; Focused : Boolean := False)
   with Pre => Valid (Area), Post => Valid (Inside) and then Within (Inside, Area);

   --  Text broken to the area's width; First is the first line shown.
   --  Returns how many lines it takes, for scrolling.
   function Paragraph (S : in out Style; C : in out Canvas; Area : Rect; Text : String;
                       Paint : Color; First : Positive := 1) return Natural
   with Pre => Valid (Area);

   --  A line to type in, scrolled so that the caret shows. Hint is shown
   --  while nothing is typed. The caret is drawn when Focused and
   --  Caret_Shown: a program that blinks it passes False every other half
   --  second.
   procedure Field (S : in out Style; C : in out Canvas; Area : Rect;
                    Input : Fenestra.Widgets.Text_Input; Focused : Boolean; Hint : String := "";
                    Caret_Shown : Boolean := True)
   with Pre => Valid (Area);

   type Button_State is (Idle, Hovered, Pressed, Disabled);
   procedure Button (S : in out Style; C : in out Canvas; Area : Rect; Label : String; State : Button_State)
   with Pre => Valid (Area);
   function Button_Width (S : in out Style; Label : String) return Positive;

   --  A name, a bar filled to Part, and a value. The bar is Good, then
   --  Warm from 0.7, then Hot from 0.9; the value says it in words too.
   procedure Meter (S : in out Style; C : in out Canvas; Area : Rect; Name : String; Part : Float; Value : String)
   with Pre => Valid (Area);

   --  Which part of a long thing is in view. Nothing when all of it is.
   procedure Scrollbar (S : in out Style; C : in out Canvas; Area : Rect; Total, Shown, First : Natural)
   with Pre => Valid (Area);

   ----------------------------------------------------------------- list

   type Row is record
      Name, About : Unbounded_String;   --  two columns, each cut to its room
   end record;
   type Rows is array (Positive range <>) of Row;

   function Row_Height (S : Style) return Positive;

   --  Scrolled so that the selected row shows; Selected counts from 1.
   procedure List (S : in out Style; C : in out Canvas; Area : Rect; Items : Rows; Selected : Natural)
   with Pre => Valid (Area);

   --  The item drawn at X, Y by List in that area, 0 for none: for a click.
   function Item_At (S : Style; Area : Rect; Count, Selected : Natural; X, Y : Coord) return Natural
   with Pre => Valid (Area);

   --------------------------------------------------------- conversation

   type Entry_Kind is (User, Reply, Note);
   type Exchange is record
      Kind : Entry_Kind := Note;
      Time : String (1 .. 5) := "     ";
      Name : Unbounded_String;
      Text : Unbounded_String;
   end record;
   type Exchanges is array (Positive range <>) of Exchange;

   --  A transcript in three columns: when, who, what. Back is how many
   --  pixels it is scrolled up from its end, and is brought within range.
   procedure Transcript (S : in out Style; C : in out Canvas; Area : Rect; Items : Exchanges; Back : in out Natural)
   with Pre => Valid (Area);

end Tabula.Widgets;
