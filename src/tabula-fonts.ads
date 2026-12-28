--  Text, drawn by FreeType with smooth edges. A font is one face at one
--  size in pixels; a character the face lacks is taken from the fallback.
with Ada.Containers.Hashed_Maps;
with Ada.Finalization;
with Ada.Strings.Unbounded;
with Fenestra.Width_Table; use Fenestra.Width_Table;
with System;
with Tabula.Canvases;      use Tabula.Canvases;

package Tabula.Fonts is

   Font_Error : exception;

   type Font is tagged limited private;

   --  The typefaces Tabula ships (fonts/README.md): every font is one of
   --  these unless a program asks for another.
   Default_Family : constant String := "Public Sans";
   Code_Family    : constant String := "Roboto Mono";

   --  The font file fontconfig finds for a name such as "Public Sans:bold",
   --  the fonts Tabula ships first. It always finds something, the nearest
   --  there is.
   function File_Of (Name : String) return String;

   --  Load the font of that name at a size in pixels; loading again
   --  replaces it (a window moved to a screen of another scale).
   procedure Load (F : in out Font; Name : String; Pixels : Positive);

   function Ascent (F : Font) return Natural;        --  the top of a line to its baseline
   function Line_Height (F : Font) return Positive;

   --  Width in pixels of UTF-8 text on one line.
   function Width (F : in out Font; S : String) return Natural;

   --  S with the top of its line at Y. Drawn inside the canvas's clip.
   procedure Draw (F : in out Font; C : in out Canvas; X, Y : Integer; S : String; Paint : Color);

private
   subtype Cover is Coverage;
   type Cover_Access is access Cover;

   type Glyph is record
      Width, Rows, Left, Top, Advance : Integer := 0;
      Ink                             : Cover_Access;
   end record;

   function Hash (C : Code_Point) return Ada.Containers.Hash_Type is (Ada.Containers.Hash_Type (C));
   package Glyph_Maps is new Ada.Containers.Hashed_Maps (Code_Point, Glyph, Hash, "=");

   --  The first 256 code points, which are most text, are kept apart from
   --  the map: looked up by index, with no hashing.
   type Glyph_Array is array (Code_Point range 0 .. 255) of Glyph;
   type Known_Array is array (Code_Point range 0 .. 255) of Boolean;

   type Font is new Ada.Finalization.Limited_Controlled with record
      Face, Spare  : System.Address := System.Null_Address;
      Glyphs       : Glyph_Maps.Map;
      Latin        : Glyph_Array;
      Known        : Known_Array := [others => False];
      Rise, Height : Natural := 0;
      Named        : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   overriding procedure Finalize (F : in out Font);
end Tabula.Fonts;
