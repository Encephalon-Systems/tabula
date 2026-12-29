--  A picture in memory. Every drawing call is cut to the canvas and to its
--  clip, so a widget can never draw outside the area it was given.
with Ada.Finalization;
with Fenestra.Geometry; use Fenestra.Geometry;
with Interfaces;
with System;

package Tabula.Canvases is

   type Canvas is tagged limited private;

   --  A new size; the picture is lost, and the clip is the whole canvas.
   procedure Resize (C : in out Canvas; Width, Height : Coord);
   function Bounds (C : Canvas) return Rect;

   function Clip (C : Canvas) return Rect;
   --  Always within Bounds, whatever R is.
   procedure Set_Clip (C : in out Canvas; R : Rect) with Pre => Valid (R);

   function Pixel (C : Canvas; X, Y : Coord) return Color
   with Pre => Contains (C.Bounds, X, Y);

   procedure Clear (C : in out Canvas; Paint : Color);   --  all of it, clip or not
   procedure Fill (C : in out Canvas; R : Rect; Paint : Color) with Pre => Valid (R);
   --  The border of R, drawn inside it.
   procedure Frame (C : in out Canvas; R : Rect; Paint : Color; Thickness : Positive := 1)
   with Pre => Valid (R);
   --  Paint over one pixel, as strongly as Cover says. X and Y may lie
   --  anywhere, for the glyph that hangs over an edge.
   procedure Blend (C : in out Canvas; X, Y : Integer; Paint : Color; Cover : Byte);

   type Coverage is array (Natural range <>) of Byte;

   --  Paint over a Width by Rows block at X, Y, each pixel as strongly as
   --  Ink says (row by row): the same as Blend on each, cut to the clip
   --  once. Drawing text is this.
   procedure Blend_Cover (C : in out Canvas; X, Y : Integer; Width, Rows : Natural; Ink : Coverage; Paint : Color)
   with Pre => Ink'Length >= Width * Rows;

   --  A picture of Width by Rows pixels at X, Y: four bytes a pixel (red,
   --  green, blue, alpha), row by row, each laid over what is there as
   --  strongly as its alpha says, cut to the clip.
   procedure Blend_Pixels (C : in out Canvas; X, Y : Integer; Width, Rows : Natural; RGBA : Coverage)
   with Pre => RGBA'Length / 4 >= Width * Rows;

   --  A binary PPM file, to look at a picture without a window.
   procedure Save (C : Canvas; Path : String);

   --  For Tabula.Windows: Width * Height words of XRGB8888, row by row.
   function Address (C : Canvas) return System.Address;

private
   type Words is array (Natural range <>) of Interfaces.Unsigned_32;
   type Words_Access is access Words;

   type Canvas is new Ada.Finalization.Limited_Controlled with record
      Data          : Words_Access;
      Width, Height : Coord := 0;
      Cut           : Rect;
   end record;

   overriding procedure Finalize (C : in out Canvas);

   function Bounds (C : Canvas) return Rect is ((0, 0, C.Width, C.Height));
   function Clip (C : Canvas) return Rect is (C.Cut);
end Tabula.Canvases;
