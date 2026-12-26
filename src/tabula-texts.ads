--  Breaking text into lines that fit a width in pixels: at spaces, and
--  inside a word only when the word alone is too wide.
with Ada.Containers.Indefinite_Vectors;
with Tabula.Fonts; use Tabula.Fonts;

package Tabula.Texts is

   package Line_Vectors is new Ada.Containers.Indefinite_Vectors (Positive, String);

   --  At least one line, "" for an empty text. A line feed always breaks.
   function Wrap (F : in out Font; S : String; Width : Positive) return Line_Vectors.Vector;

   --  S if it fits Width, else as much of it as fits with "…" after it.
   function Shorten (F : in out Font; S : String; Width : Natural) return String;

end Tabula.Texts;
