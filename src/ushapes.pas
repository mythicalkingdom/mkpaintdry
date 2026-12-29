{ The barriers as one picture: the outlines that ulevel works out, filled with bricks, leaves or
  stone, with a shaded rim and a soft shadow. }
unit ushapes;

{$mode objfpc}{$H+}

interface

uses
  ulevel;

type
  TPixels = array of LongWord;   { $AARRGGBB, Width by Height }

procedure DrawBarriers(Level: TLevel; out Pix: TPixels);

implementation

procedure DrawBarriers(Level: TLevel; out Pix: TPixels);
var
  X, Y: Integer;

  { barrier, and on the map }
  function Filled(AX, AY: Integer): Boolean;
  begin
    Result := (AX >= 0) and (AY >= 0) and (AX < Width) and (AY < Height) and Level.Solid(AX, AY);
  end;

  { a fixed scatter, for leaves and grain }
  function Speck(Size, Odds: Integer): Boolean;
  begin
    Result := ((X div Size) * 37 + (Y div Size) * 91 + (X div Size) * (Y div Size)) mod Odds = 0;
  end;

  function Edge(D: Integer): Boolean;
  begin
    Result := not Filled(X + D, Y) or not Filled(X, Y + D);
  end;

  { base, lit side, shaded side, rim }
  function Shade(Base, Light, Dark, Rim: LongWord): LongWord;
  begin
    if Edge(1) or Edge(-1) then Result := Rim
    else if Edge(-2) then Result := Light
    else if Edge(2) then Result := Dark
    else Result := Base;
  end;

var
  Brick: Boolean;
begin
  SetLength(Pix, Width * Height);
  for Y := 0 to Height - 1 do
    for X := 0 to Width - 1 do
      if Filled(X, Y) then
        case Level.Ground[Y div Cell][X div Cell + 1] of
          '#':
            begin
              Brick := (Y mod 5 <> 0) and ((X + 4 * ((Y div 5) and 1)) mod 8 <> 0);
              if Brick then Pix[Y * Width + X] := Shade($FFB85A44, $FFD2765A, $FF98452F, $FF6E3428)
              else Pix[Y * Width + X] := Shade($FFB8A89A, $FFD0C2B4, $FF968678, $FF6E3428);
            end;
          'T':
            if Speck(2, 11) then Pix[Y * Width + X] := Shade($FF52A454, $FF6CBC64, $FF34823E, $FF1E4A28)
            else Pix[Y * Width + X] := Shade($FF347C3E, $FF5AAC58, $FF266030, $FF1E4A28);
        else
          if Speck(2, 13) then Pix[Y * Width + X] := Shade($FF7C7E8C, $FFB4B6C2, $FF646674, $FF464856)
          else Pix[Y * Width + X] := Shade($FF90929E, $FFBEC0CC, $FF6C6E7C, $FF464856);
        end
      else if Filled(X - 2, Y - 3) then
        Pix[Y * Width + X] := $48000000     { shadow }
      else
        Pix[Y * Width + X] := 0;
end;

end.
