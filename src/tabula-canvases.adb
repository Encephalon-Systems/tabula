with Ada.Streams.Stream_IO;
with Ada.Unchecked_Deallocation;
with Interfaces; use Interfaces;

package body Tabula.Canvases is

   procedure Free is new Ada.Unchecked_Deallocation (Words, Words_Access);

   function Pack (P : Color) return Unsigned_32 is
     (Shift_Left (Unsigned_32 (P.R), 16) or Shift_Left (Unsigned_32 (P.G), 8) or Unsigned_32 (P.B));

   function Unpack (W : Unsigned_32) return Color is
     ((R => Byte (Shift_Right (W, 16) and 255), G => Byte (Shift_Right (W, 8) and 255), B => Byte (W and 255)));

   overriding procedure Finalize (C : in out Canvas) is
   begin
      Free (C.Data);
   end Finalize;

   procedure Resize (C : in out Canvas; Width, Height : Coord) is
   begin
      Free (C.Data);
      C.Width := Width;
      C.Height := Height;
      C.Data := new Words (0 .. Width * Height - 1);
      C.Clear ((0, 0, 0));
      C.Cut := C.Bounds;
   end Resize;

   procedure Set_Clip (C : in out Canvas; R : Rect) is
      Cut : constant Rect := Intersection (C.Bounds, R);
   begin
      C.Cut := (if Is_Empty (Cut) then (others => 0) else Cut);
   end Set_Clip;

   function Pixel (C : Canvas; X, Y : Coord) return Color is (Unpack (C.Data (Y * C.Width + X)));

   procedure Clear (C : in out Canvas; Paint : Color) is
      W : constant Unsigned_32 := Pack (Paint);
   begin
      --  A loop: an aggregate this large would be built on the stack.
      for P of C.Data.all loop
         P := W;
      end loop;
   end Clear;

   procedure Fill (C : in out Canvas; R : Rect; Paint : Color) is
      A : constant Rect := Intersection (C.Cut, R);
      W : constant Unsigned_32 := Pack (Paint);
   begin
      if Is_Empty (A) then
         return;
      end if;
      for Y in A.Y .. A.Y + A.Height - 1 loop
         for P of C.Data (Y * C.Width + A.X .. Y * C.Width + A.X + A.Width - 1) loop
            P := W;
         end loop;
      end loop;
   end Fill;

   procedure Frame (C : in out Canvas; R : Rect; Paint : Color; Thickness : Positive := 1) is
      T  : constant Natural := Natural'Min (Thickness, Natural'Min (R.Width, R.Height));
   begin
      C.Fill ((R.X, R.Y, R.Width, T), Paint);
      C.Fill ((R.X, R.Y + R.Height - T, R.Width, T), Paint);
      C.Fill ((R.X, R.Y, T, R.Height), Paint);
      C.Fill ((R.X + R.Width - T, R.Y, T, R.Height), Paint);
   end Frame;

   procedure Blend (C : in out Canvas; X, Y : Integer; Paint : Color; Cover : Byte) is
   begin
      if Cover = 0 or else X not in Coord or else Y not in Coord or else not Contains (C.Cut, X, Y) then
         return;
      end if;
      declare
         Under : constant Color := C.Pixel (X, Y);
         A     : constant Natural := Natural (Cover);
         function Mix (U, O : Byte) return Byte is
           (Byte ((Natural (O) * A + Natural (U) * (255 - A) + 127) / 255));
      begin
         C.Data (Y * C.Width + X) :=
           Pack ((Mix (Under.R, Paint.R), Mix (Under.G, Paint.G), Mix (Under.B, Paint.B)));
      end;
   end Blend;

   procedure Save (C : Canvas; Path : String) is
      use Ada.Streams, Ada.Streams.Stream_IO;
      F    : File_Type;
      W    : constant String := C.Width'Image;
      H    : constant String := C.Height'Image;
      Head : constant String := "P6" & W & H & " 255" & ASCII.LF;
      Row  : Stream_Element_Array (1 .. Stream_Element_Offset (C.Width) * 3);
   begin
      Create (F, Out_File, Path);
      String'Write (Stream (F), Head);
      for Y in 0 .. C.Height - 1 loop
         for X in 0 .. C.Width - 1 loop
            declare
               P : constant Color := C.Pixel (X, Y);
               I : constant Stream_Element_Offset := Stream_Element_Offset (X) * 3;
            begin
               Row (I + 1 .. I + 3) := [Stream_Element (P.R), Stream_Element (P.G), Stream_Element (P.B)];
            end;
         end loop;
         Write (F, Row);
      end loop;
      Close (F);
   end Save;

   function Address (C : Canvas) return System.Address is (C.Data.all'Address);

end Tabula.Canvases;
