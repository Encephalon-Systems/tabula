--  Tabula: a graphical user-interface library in Ada, the companion of
--  Fenestra (which draws on a terminal). Immediate mode, as there: each
--  frame, widgets draw into a Canvas of pixels, and the window shows it.
--
--  Tabula.Canvases   the pixels: fills, frames, blending, a clip
--  Tabula.Fonts      text by FreeType; fonts by name through fontconfig
--  Tabula.Texts      wrapping by measured width
--  Tabula.Widgets    bars, titled panels, paragraphs, fields, buttons, meters
--  Tabula.Windows    a window by SDL3: showing a canvas, and events
--
--  Rectangles, splitting an area, and UTF-8 are Fenestra's own packages.
--  Only Tabula.Windows needs a screen, so any picture can be tested.
package Tabula with Pure is

   type Byte is range 0 .. 255;

   type Color is record
      R, G, B : Byte := 0;
   end record;

   --  The institutional look: a dark ground, navy bars, slate for what
   --  labels, paper for what is read, and a colour only where it means
   --  something. Corners are square; nothing glows or moves.
   type Theme is record
      Ground     : Color := (12, 15, 21);     --  behind everything
      Surface    : Color := (18, 22, 30);     --  inside panels
      Bar        : Color := (24, 40, 68);     --  title and status bars
      Line       : Color := (64, 78, 100);    --  borders
      Label      : Color := (138, 152, 174);  --  titles, times, notes
      Ink        : Color := (236, 238, 242);  --  what is read
      Accent     : Color := (112, 156, 212);  --  focus, the speaker
      Emphasis   : Color := (232, 222, 170);  --  the assistant's replies
      Good       : Color := (90, 170, 110);
      Warm       : Color := (215, 165, 60);
      Hot        : Color := (205, 85, 70);
   end record;

   Institutional : constant Theme := (others => <>);

   --  A sheet of paper, for what is read as a printed document: dark ink
   --  on white, the same colours meaning the same things.
   Paper : constant Theme :=
     (Ground   => (241, 242, 245),   --  a code block's ground
      Surface  => (255, 255, 255),   --  the sheet
      Bar      => (24, 40, 68),
      Line     => (196, 201, 210),
      Label    => (88, 96, 110),
      Ink      => (24, 27, 33),
      Accent   => (28, 82, 170),
      Emphasis => (120, 96, 20),
      Good     => (30, 120, 60),
      Warm     => (255, 232, 140),   --  the highlighter
      Hot      => (180, 50, 40));

   --  The contrast of two colours as WCAG 2 defines it, 1.0 .. 21.0; text
   --  that is to be read needs 4.5.
   function Contrast (A, B : Color) return Float;

end Tabula;
