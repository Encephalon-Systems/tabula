with Ada.Numerics.Elementary_Functions; use Ada.Numerics.Elementary_Functions;

package body Tabula is

   function Luminance (C : Color) return Float is
      function Linear (V : Byte) return Float is
         S : constant Float := Float (V) / 255.0;
      begin
         return (if S <= 0.03928 then S / 12.92 else ((S + 0.055) / 1.055) ** 2.4);
      end Linear;
   begin
      return 0.2126 * Linear (C.R) + 0.7152 * Linear (C.G) + 0.0722 * Linear (C.B);
   end Luminance;

   function Contrast (A, B : Color) return Float is
      LA : constant Float := Luminance (A);
      LB : constant Float := Luminance (B);
   begin
      return (Float'Max (LA, LB) + 0.05) / (Float'Min (LA, LB) + 0.05);
   end Contrast;

end Tabula;
