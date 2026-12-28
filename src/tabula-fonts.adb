with Ada.Command_Line;
with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Unchecked_Deallocation;
with GNAT.OS_Lib;
with Fenestra.UTF8;
with Interfaces.C;            use Interfaces.C;
with Interfaces.C.Strings;    use Interfaces.C.Strings;
with System.Storage_Elements; use System.Storage_Elements;

package body Tabula.Fonts is

   use type System.Address;

   ------------------------------------------------------------- FreeType

   function FT_Init_FreeType (Lib : out System.Address) return int
   with Import, Convention => C, External_Name => "FT_Init_FreeType";
   function FT_New_Face (Lib : System.Address; Path : char_array; Index : long; Face : out System.Address) return int
   with Import, Convention => C, External_Name => "FT_New_Face";
   function FT_Done_Face (Face : System.Address) return int
   with Import, Convention => C, External_Name => "FT_Done_Face";
   function FT_Set_Pixel_Sizes (Face : System.Address; W, H : unsigned) return int
   with Import, Convention => C, External_Name => "FT_Set_Pixel_Sizes";
   function FT_Get_Char_Index (Face : System.Address; C : unsigned_long) return unsigned
   with Import, Convention => C, External_Name => "FT_Get_Char_Index";
   function FT_Load_Glyph (Face : System.Address; Index : unsigned; Flags : int) return int
   with Import, Convention => C, External_Name => "FT_Load_Glyph";

   Load_Render_Light : constant int := 16#1_0004#;   --  FT_LOAD_RENDER, FT_LOAD_TARGET_LIGHT

   --  The fields read of FreeType's public structures, at their places on
   --  a 64-bit Unix (freetype.h, LP64); the tests would show a wrong one.
   type Bitmap is record
      Rows, Width : unsigned;
      Pitch       : int;
      Buffer      : System.Address;
   end record with Convention => C;

   type Slot is record
      Advance_X : long;
      Bits      : Bitmap;
      Left, Top : int;
   end record;
   for Slot use record
      Advance_X at 128 range 0 .. 63;
      Bits      at 152 range 0 .. 191;
      Left      at 192 range 0 .. 31;
      Top       at 196 range 0 .. 31;
   end record;

   type Face_Head is record
      Glyph, Size : System.Address;
   end record;
   for Face_Head use record
      Glyph at 152 range 0 .. 63;
      Size  at 160 range 0 .. 63;
   end record;

   type Size_Head is record
      Ascender, Descender, Height : long;   --  in 64ths of a pixel
   end record;
   for Size_Head use record
      Ascender  at 48 range 0 .. 63;
      Descender at 56 range 0 .. 63;
      Height    at 64 range 0 .. 63;
   end record;

   Library : System.Address := System.Null_Address;

   ----------------------------------------------------------- fontconfig

   function FcNameParse (Name : char_array) return System.Address
   with Import, Convention => C, External_Name => "FcNameParse";
   function FcConfigSubstitute (Config, Pattern : System.Address; Kind : int) return int
   with Import, Convention => C, External_Name => "FcConfigSubstitute";
   procedure FcDefaultSubstitute (Pattern : System.Address)
   with Import, Convention => C, External_Name => "FcDefaultSubstitute";
   function FcFontMatch (Config, Pattern : System.Address; Result : out int) return System.Address
   with Import, Convention => C, External_Name => "FcFontMatch";
   function FcPatternGetString (Pattern : System.Address; Object : char_array; N : int; S : out chars_ptr) return int
   with Import, Convention => C, External_Name => "FcPatternGetString";
   procedure FcPatternDestroy (Pattern : System.Address)
   with Import, Convention => C, External_Name => "FcPatternDestroy";
   function FcConfigAppFontAddDir (Config : System.Address; Dir : char_array) return int
   with Import, Convention => C, External_Name => "FcConfigAppFontAddDir";

   --  The fonts Tabula ships (fonts/README.md): its folder, found once and
   --  added to fontconfig's, so their names find them first.
   Bundled_Looked_For : Boolean := False;

   procedure Add_Bundled is
      use Ada.Directories;

      function Is_Fonts (Dir : String) return Boolean is
        (Dir /= "" and then Exists (Dir) and then Kind (Dir) = Directory
         and then Exists (Compose (Dir, "public-sans")));

      function Program_Dir return String is
         Name : constant String := Ada.Command_Line.Command_Name;
      begin
         for C of Name loop
            if C = '/' then
               return Containing_Directory (Full_Name (Name));
            end if;
         end loop;
         declare
            Found : GNAT.OS_Lib.String_Access := GNAT.OS_Lib.Locate_Exec_On_Path (Name);
         begin
            if GNAT.OS_Lib."=" (Found, null) then
               return "";
            end if;
            return Dir : constant String := Containing_Directory (Found.all) do
               GNAT.OS_Lib.Free (Found);
            end return;
         end;
      exception
         when others => return "";
      end Program_Dir;

      --  Not added (FcFalse): installed fonts are used, as before.
      procedure Add (Dir : String) is
         Added : constant int := FcConfigAppFontAddDir (System.Null_Address, To_C (Full_Name (Dir)));
         pragma Unreferenced (Added);
      begin
         null;
      end Add;
   begin
      if Bundled_Looked_For then
         return;
      end if;
      Bundled_Looked_For := True;
      if Ada.Environment_Variables.Exists ("TABULA_FONTS")
        and then Is_Fonts (Ada.Environment_Variables.Value ("TABULA_FONTS"))
      then
         Add (Ada.Environment_Variables.Value ("TABULA_FONTS"));
         return;
      end if;
      declare
         Here : constant String := Program_Dir;
      begin
         if Here = "" then
            return;
         end if;
         for Tail in 1 .. 4 loop
            declare
               Dir : constant String :=
                 Here & (case Tail is when 1 => "/fonts", when 2 => "/../fonts", when 3 => "/../../tabula/fonts",
                                      when others => "/../../../tabula/fonts");
            begin
               if Is_Fonts (Dir) then
                  Add (Dir);
                  return;
               end if;
            end;
         end loop;
      end;
   exception
      when others => null;   --  installed fonts are used
   end Add_Bundled;

   function File_Of (Name : String) return String is
      Asked : System.Address;
      Found : System.Address;
      Result : int;   --  says no more than Found does
      Path  : chars_ptr;
   begin
      Add_Bundled;
      Asked := FcNameParse (To_C (Name));
      if Asked = System.Null_Address then
         raise Font_Error with "not a font name: " & Name;
      end if;
      if FcConfigSubstitute (System.Null_Address, Asked, 0) = 0 then
         FcPatternDestroy (Asked);
         raise Font_Error with "fontconfig is out of memory";
      end if;
      FcDefaultSubstitute (Asked);
      Found := FcFontMatch (System.Null_Address, Asked, Result);
      FcPatternDestroy (Asked);
      if Found = System.Null_Address then
         raise Font_Error with "no font for " & Name;
      end if;
      if FcPatternGetString (Found, To_C ("file"), 0, Path) /= 0 then
         FcPatternDestroy (Found);
         raise Font_Error with "no font file for " & Name;
      end if;
      return S : constant String := Value (Path) do
         FcPatternDestroy (Found);
      end return;
   end File_Of;

   ---------------------------------------------------------------- fonts

   procedure Free is new Ada.Unchecked_Deallocation (Cover, Cover_Access);

   overriding procedure Finalize (F : in out Font) is
      Ignored : int;
   begin
      for G of F.Glyphs loop
         Free (G.Ink);
      end loop;
      F.Glyphs.Clear;
      for K in F.Latin'Range loop
         if F.Known (K) then
            Free (F.Latin (K).Ink);
            F.Known (K) := False;
         end if;
      end loop;
      if F.Face /= System.Null_Address then
         Ignored := FT_Done_Face (F.Face);
         F.Face := System.Null_Address;
      end if;
      if F.Spare /= System.Null_Address then
         Ignored := FT_Done_Face (F.Spare);
         F.Spare := System.Null_Address;
      end if;
   end Finalize;

   function Open (Path : String; Pixels : Positive) return System.Address is
      Face    : System.Address;
      Ignored : int;
   begin
      if Library = System.Null_Address and then FT_Init_FreeType (Library) /= 0 then
         raise Font_Error with "FreeType does not start";
      end if;
      if FT_New_Face (Library, To_C (Path), 0, Face) /= 0 then
         raise Font_Error with "cannot open " & Path;
      end if;
      if FT_Set_Pixel_Sizes (Face, 0, unsigned (Pixels)) /= 0 then
         Ignored := FT_Done_Face (Face);
         raise Font_Error with Path & " has no size" & Pixels'Image;
      end if;
      return Face;
   end Open;

   procedure Load (F : in out Font; Name : String; Pixels : Positive) is
   begin
      F.Finalize;
      F.Named := Ada.Strings.Unbounded.To_Unbounded_String (Name);
      F.Face := Open (File_Of (Name), Pixels);
      F.Spare := Open (File_Of ("DejaVu Sans"), Pixels);   --  symbols: check marks, arrows
      declare
         Head : Face_Head with Import, Address => F.Face;
         Size : Size_Head with Import, Address => Head.Size;
      begin
         F.Rise := Natural ((Size.Ascender + 63) / 64);
         F.Height := Positive'Max (1, Natural ((Size.Height + 63) / 64));
      end;
   end Load;

   function Ascent (F : Font) return Natural is (F.Rise);
   function Line_Height (F : Font) return Positive is (F.Height);

   --  A glyph from FreeType, rendered.
   function Render (F : Font; C : Code_Point) return Glyph;

   function Get (F : in out Font; C : Code_Point) return Glyph is
   begin
      if C in F.Latin'Range then
         if not F.Known (C) then
            F.Latin (C) := Render (F, C);
            F.Known (C) := True;
         end if;
         return F.Latin (C);
      end if;
      declare
         At_C : constant Glyph_Maps.Cursor := F.Glyphs.Find (C);
      begin
         if Glyph_Maps.Has_Element (At_C) then
            return Glyph_Maps.Element (At_C);
         end if;
      end;
      return G : constant Glyph := Render (F, C) do
         F.Glyphs.Insert (C, G);
      end return;
   end Get;

   function Render (F : Font; C : Code_Point) return Glyph is
      Face  : System.Address := F.Face;
      Index : unsigned;
      G     : Glyph;
   begin
      if Face = System.Null_Address then
         raise Font_Error with "no font is loaded";
      end if;
      Index := FT_Get_Char_Index (Face, unsigned_long (C));
      if Index = 0 and then FT_Get_Char_Index (F.Spare, unsigned_long (C)) /= 0 then
         Face := F.Spare;
         Index := FT_Get_Char_Index (Face, unsigned_long (C));
      end if;
      if FT_Load_Glyph (Face, Index, Load_Render_Light) = 0 then
         declare
            Head : Face_Head with Import, Address => Face;
            S    : Slot with Import, Address => Head.Glyph;
         begin
            G := (Width   => Integer (S.Bits.Width), Rows => Integer (S.Bits.Rows),
                  Left    => Integer (S.Left), Top => Integer (S.Top),
                  Advance => Integer ((S.Advance_X + 32) / 64), Ink => null);
            if G.Width > 0 and then G.Rows > 0 then
               G.Ink := new Cover (0 .. G.Width * G.Rows - 1);
               for Y in 0 .. G.Rows - 1 loop
                  declare
                     Row : Storage_Array (1 .. Storage_Offset (G.Width))
                     with Import, Address => S.Bits.Buffer + Storage_Offset (Y) * Storage_Offset (S.Bits.Pitch);
                  begin
                     for X in 0 .. G.Width - 1 loop
                        G.Ink (Y * G.Width + X) := Byte (Row (Storage_Offset (X + 1)));
                     end loop;
                  end;
               end loop;
            end if;
         end;
      end if;
      return G;
   end Render;

   function Width (F : in out Font; S : String) return Natural is
      I    : Positive := S'First;
      Next : Positive;
      C    : Code_Point;
      Sum  : Natural := 0;
   begin
      while I <= S'Last loop
         if S (I) < Character'Val (128) then
            C := Character'Pos (S (I));
            Next := I + 1;
         else
            Fenestra.UTF8.Decode (S, I, C, Next);
         end if;
         Sum := Sum + Natural'Max (0, Get (F, C).Advance);
         I := Next;
      end loop;
      return Sum;
   end Width;

   procedure Draw (F : in out Font; C : in out Canvas; X, Y : Integer; S : String; Paint : Color) is
      I    : Positive := S'First;
      Next : Positive;
      Code : Code_Point;
      Pen  : Integer := X;
   begin
      while I <= S'Last loop
         if S (I) < Character'Val (128) then
            Code := Character'Pos (S (I));
            Next := I + 1;
         else
            Fenestra.UTF8.Decode (S, I, Code, Next);
         end if;
         declare
            G : constant Glyph := Get (F, Code);
         begin
            if G.Ink /= null then
               Blend_Cover (C, Pen + G.Left, Y + F.Rise - G.Top, G.Width, G.Rows, G.Ink.all, Paint);
            end if;
            Pen := Pen + G.Advance;
         end;
         I := Next;
      end loop;
   end Draw;

end Tabula.Fonts;
