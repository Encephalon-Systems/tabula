--  A window, by SDL3: it shows a Canvas, and turns what the user does into
--  events. All of it from one task, the one that opened the window.
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Fenestra.Geometry;     use Fenestra.Geometry;
with Tabula.Canvases;       use Tabula.Canvases;
private with Ada.Finalization;
private with System;

package Tabula.Windows is

   Window_Error : exception;

   type Window is tagged limited private;

   --  Width and Height are for a screen of ordinary density; on a denser
   --  one the window has more pixels, and Scale says how many more.
   procedure Open (W : in out Window; Title : String; Width, Height : Positive);

   --  How much larger than on an ordinary screen things should be drawn:
   --  1.0, 1.5, 2.0. It can change when Resized comes.
   function Scale (W : Window) return Float;

   --  Give the canvas the window's size in pixels.
   procedure Fit (W : Window; C : in out Canvas);
   --  Show the canvas. One of another size is shown cut to the window.
   procedure Show (W : Window; C : Canvas);

   type Key is
     (Other, Enter, Escape, Backspace, Tab, Delete, Left, Right, Up, Down, Home, End_Key, Page_Up, Page_Down);

   type Event_Kind is
     (Nothing,         --  the wait ran out
      Close,           --  the user closed the window
      Redraw,          --  the size, the scale or what covered it changed
      Key_Press,
      Typed,           --  text entered, by the keyboard or an input method
      Pointer_Moved, Button_Down, Button_Up,   --  the main button
      Wheel);

   type Event (Kind : Event_Kind := Nothing) is record
      case Kind is
         when Key_Press =>
            Pressed          : Key;
            Letter           : Character;   --  for shortcuts: 'a' .. 'z', or ' '
            Ctrl, Shift, Alt : Boolean;
         when Typed =>
            Text : Unbounded_String;        --  UTF-8
         when Pointer_Moved | Button_Down | Button_Up =>
            X, Y : Coord;                   --  in the canvas's pixels
         when Wheel =>
            Up_By : Float;                  --  notches, away from the user
         when others =>
            null;
      end case;
   end record;

   --  The next event, waiting up to Within for one.
   function Next (W : Window; Within : Duration) return Event;

   --  The pointer's look while it is over the window: the arrow, the
   --  text beam (over text one can click into) or the hand (over a link).
   type Pointer_Shape is (Arrow, Text_Beam, Hand);
   procedure Set_Pointer (W : Window; Shape : Pointer_Shape);

   function Clipboard return String;
   procedure Set_Clipboard (S : String);

private
   type Window is new Ada.Finalization.Limited_Controlled with record
      Handle : System.Address := System.Null_Address;
   end record;

   overriding procedure Finalize (W : in out Window);
end Tabula.Windows;
