with Interfaces;           use Interfaces;
with Interfaces.C;         use Interfaces.C;
with Interfaces.C.Strings; use Interfaces.C.Strings;

package body Tabula.Windows is

   use type System.Address;

   function SDL_Init (Flags : Unsigned_32) return C_bool with Import, Convention => C, External_Name => "SDL_Init";
   function SDL_GetError return chars_ptr with Import, Convention => C, External_Name => "SDL_GetError";
   function SDL_CreateWindow (Title : char_array; W, H : int; Flags : Unsigned_64) return System.Address
   with Import, Convention => C, External_Name => "SDL_CreateWindow";
   procedure SDL_DestroyWindow (W : System.Address) with Import, Convention => C, External_Name => "SDL_DestroyWindow";
   function SDL_SetWindowMinimumSize (W : System.Address; X, Y : int) return C_bool
   with Import, Convention => C, External_Name => "SDL_SetWindowMinimumSize";
   function SDL_StartTextInput (W : System.Address) return C_bool
   with Import, Convention => C, External_Name => "SDL_StartTextInput";
   function SDL_GetWindowDisplayScale (W : System.Address) return C_float
   with Import, Convention => C, External_Name => "SDL_GetWindowDisplayScale";
   function SDL_GetWindowPixelDensity (W : System.Address) return C_float
   with Import, Convention => C, External_Name => "SDL_GetWindowPixelDensity";
   function SDL_GetWindowSizeInPixels (W : System.Address; X, Y : out int) return C_bool
   with Import, Convention => C, External_Name => "SDL_GetWindowSizeInPixels";
   function SDL_GetWindowSurface (W : System.Address) return System.Address
   with Import, Convention => C, External_Name => "SDL_GetWindowSurface";
   function SDL_UpdateWindowSurface (W : System.Address) return C_bool
   with Import, Convention => C, External_Name => "SDL_UpdateWindowSurface";
   function SDL_ConvertPixels
     (W, H : int; From : Unsigned_32; Src : System.Address; Src_Pitch : int;
      To : Unsigned_32; Dst : System.Address; Dst_Pitch : int) return C_bool
   with Import, Convention => C, External_Name => "SDL_ConvertPixels";
   function SDL_WaitEventTimeout (E : System.Address; Milliseconds : int) return C_bool
   with Import, Convention => C, External_Name => "SDL_WaitEventTimeout";
   function SDL_GetClipboardText return chars_ptr
   with Import, Convention => C, External_Name => "SDL_GetClipboardText";
   function SDL_SetClipboardText (S : char_array) return C_bool
   with Import, Convention => C, External_Name => "SDL_SetClipboardText";
   procedure SDL_free (P : chars_ptr) with Import, Convention => C, External_Name => "SDL_free";
   function SDL_CreateSystemCursor (Id : int) return System.Address
   with Import, Convention => C, External_Name => "SDL_CreateSystemCursor";
   function SDL_SetCursor (Cursor : System.Address) return C_bool
   with Import, Convention => C, External_Name => "SDL_SetCursor";

   XRGB8888 : constant Unsigned_32 := 16#1616_1804#;

   --  SDL_Surface, as far as it is read.
   type Surface is record
      Flags, Format : Unsigned_32;
      W, H, Pitch   : int;
      Pixels        : System.Address;
   end record with Convention => C;

   --  SDL_Event is a union of 128 bytes. The fields read of it lie at these
   --  places in SDL 3 (SDL_events.h, 64-bit); which are there depends on
   --  the kind, the first four bytes.
   type Raw is array (0 .. 127) of Unsigned_8 with Convention => C, Alignment => 8;
   Button_At   : constant := 24;   --  buttons: 1 byte
   Text_At     : constant := 24;   --  text input: a pointer
   Wheel_At    : constant := 28;   --  the wheel: a float
   Key_At      : constant := 28;   --  keys: 4 bytes
   Modifier_At : constant := 32;   --  keys: 2 bytes
   X_At        : constant := 28;   --  motion and buttons: floats
   Y_At        : constant := 32;

   procedure Check (Fine : C_bool; What : String) is
   begin
      if not Fine then
         raise Window_Error with What & ": " & Value (SDL_GetError);
      end if;
   end Check;

   procedure Open (W : in out Window; Title : String; Width, Height : Positive) is
      Resizable_Dense : constant := 16#2020#;   --  SDL_WINDOW_RESIZABLE, SDL_WINDOW_HIGH_PIXEL_DENSITY
   begin
      Check (SDL_Init (16#20#), "no display");   --  SDL_INIT_VIDEO
      W.Finalize;
      W.Handle := SDL_CreateWindow (To_C (Title), int (Width), int (Height), Resizable_Dense);
      Check (C_bool (W.Handle /= System.Null_Address), "no window");
      Check (SDL_SetWindowMinimumSize (W.Handle, 480, 320), "no smallest size");
      Check (SDL_StartTextInput (W.Handle), "no text input");
   end Open;

   overriding procedure Finalize (W : in out Window) is
   begin
      if W.Handle /= System.Null_Address then
         SDL_DestroyWindow (W.Handle);
         W.Handle := System.Null_Address;
      end if;
   end Finalize;

   function Scale (W : Window) return Float is
      S : constant Float := Float (SDL_GetWindowDisplayScale (W.Handle));
   begin
      return (if S > 0.0 then S else 1.0);
   end Scale;

   procedure Fit (W : Window; C : in out Canvas) is
      X, Y : int;
   begin
      Check (SDL_GetWindowSizeInPixels (W.Handle, X, Y), "no window size");
      if C.Bounds.Width /= Natural (X) or else C.Bounds.Height /= Natural (Y) then
         C.Resize (Natural (X), Natural (Y));
      end if;
   end Fit;

   procedure Show (W : Window; C : Canvas) is
      At_S : constant System.Address := SDL_GetWindowSurface (W.Handle);
   begin
      Check (C_bool (At_S /= System.Null_Address), "nothing to draw on");
      if Is_Empty (C.Bounds) then
         return;
      end if;
      declare
         S : Surface with Import, Address => At_S;
      begin
         Check (SDL_ConvertPixels (int'Min (S.W, int (C.Bounds.Width)), int'Min (S.H, int (C.Bounds.Height)),
                                   XRGB8888, C.Address, int (C.Bounds.Width) * 4,
                                   S.Format, S.Pixels, S.Pitch), "cannot draw");
      end;
      Check (SDL_UpdateWindowSurface (W.Handle), "cannot show");
   end Show;

   function Named (Code : Unsigned_32) return Key is
     (case Code is
         when 16#0D# | 16#4000_0058# => Enter,
         when 16#1B#        => Escape,
         when 16#08#        => Backspace,
         when 16#09#        => Tab,
         when 16#7F#        => Delete,
         when 16#4000_0050# => Left,
         when 16#4000_004F# => Right,
         when 16#4000_0052# => Up,
         when 16#4000_0051# => Down,
         when 16#4000_004A# => Home,
         when 16#4000_004D# => End_Key,
         when 16#4000_004B# => Page_Up,
         when 16#4000_004E# => Page_Down,
         when others        => Other);

   function Next (W : Window; Within : Duration) return Event is
      E    : Raw := [others => 0];
      Kind : Unsigned_32 with Import, Address => E'Address;

      function Place (At_Byte : Natural) return Coord is
         V : C_float with Import, Address => E (At_Byte)'Address;
         P : constant Float := Float (V) * Float (SDL_GetWindowPixelDensity (W.Handle));
      begin
         return Coord (Float'Max (0.0, Float'Min (Float (Max_Extent), P)));
      end Place;
   begin
      if not SDL_WaitEventTimeout (E'Address, int (Duration'Min (Within, 86_400.0) * 1000)) then
         return (Kind => Nothing);
      end if;
      case Kind is
         when 16#100# | 16#210# =>              --  quit, close requested
            return (Kind => Close);
         when 16#204# | 16#206# | 16#207# | 16#214# =>   --  exposed, resized, its pixels, its scale
            return (Kind => Redraw);
         when 16#300# =>
            declare
               Code : Unsigned_32 with Import, Address => E (Key_At)'Address;
               Held : Unsigned_16 with Import, Address => E (Modifier_At)'Address;
            begin
               return (Kind    => Key_Press,
                       Pressed => Named (Code),
                       Letter  => (if Code in 97 .. 122 then Character'Val (Code) else ' '),
                       Ctrl    => (Held and 16#C0#) /= 0,
                       Shift   => (Held and 16#3#) /= 0,
                       Alt     => (Held and 16#300#) /= 0);
            end;
         when 16#303# =>
            declare
               Text : chars_ptr with Import, Address => E (Text_At)'Address;
            begin
               return (Kind => Typed, Text => To_Unbounded_String (if Text = Null_Ptr then "" else Value (Text)));
            end;
         when 16#400# =>
            return (Pointer_Moved, Place (X_At), Place (Y_At));
         when 16#401# | 16#402# =>
            if E (Button_At) = 1 then
               return (if Kind = 16#401# then (Button_Down, Place (X_At), Place (Y_At))
                       else (Button_Up, Place (X_At), Place (Y_At)));
            end if;
         when 16#403# =>
            declare
               V : C_float with Import, Address => E (Wheel_At)'Address;
            begin
               return (Kind => Wheel, Up_By => Float (V));
            end;
         when others =>
            null;
      end case;
      return (Kind => Nothing);
   end Next;

   --  SDL_SystemCursor: DEFAULT is 0, TEXT 1, POINTER 11. Each is made
   --  once, when first wanted, and kept for the program's life.
   System_Cursor : constant array (Pointer_Shape) of int := [Arrow => 0, Text_Beam => 1, Hand => 11];
   Cursors       : array (Pointer_Shape) of System.Address := [others => System.Null_Address];
   Shown         : Pointer_Shape := Arrow;

   procedure Set_Pointer (W : Window; Shape : Pointer_Shape) is
   begin
      if Shape = Shown or else W.Handle = System.Null_Address then
         return;
      end if;
      if Cursors (Shape) = System.Null_Address then
         Cursors (Shape) := SDL_CreateSystemCursor (System_Cursor (Shape));
      end if;
      --  A desktop without the shape keeps the one it shows: not an error.
      if Cursors (Shape) /= System.Null_Address and then Boolean (SDL_SetCursor (Cursors (Shape))) then
         Shown := Shape;
      end if;
   end Set_Pointer;

   function Clipboard return String is
      P : constant chars_ptr := SDL_GetClipboardText;
   begin
      if P = Null_Ptr then
         return "";
      end if;
      return S : constant String := Value (P) do
         SDL_free (P);
      end return;
   end Clipboard;

   procedure Set_Clipboard (S : String) is
   begin
      Check (SDL_SetClipboardText (To_C (S)), "the clipboard is not to be had");
   end Set_Clipboard;

end Tabula.Windows;
