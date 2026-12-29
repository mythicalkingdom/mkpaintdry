{ The paint rules, and that every level can be read and painted. }
program tests;

{$mode objfpc}{$H+}

uses
  Classes, SysUtils, ulevel;

var
  Failed: Integer = 0;

procedure Check(Ok: Boolean; const What: string);
begin
  if Ok then Exit;
  Inc(Failed);
  WriteLn('FAIL  ', What);
end;

{ a level with the given rows at its top, the rest being ground }
function Map(const Top: array of string): string;
var
  I: Integer;
  S: string;
begin
  Result := 'time 30' + LineEnding + 'dry 9' + LineEnding + 'map' + LineEnding;
  for I := 0 to Rows - 1 do
  begin
    if I <= High(Top) then S := Top[I] else S := '';
    Result := Result + S + StringOfChar('.', Cols - Length(S)) + LineEnding;
  end;
end;

{ A plain painter with no animals about: go to the nearest spot beside paint still wanted, carry
  on a little so that the brush, trailing, gets there, and again.  Returns the seconds taken.
  A person should do better; a level this bot cannot finish in time is too hard. }
function Bot(L: TLevel): Single;
const
  Step_ = 4;                       { pixels between the places it considers }
  GW = Width div Step_;
  GH = Height div Step_;
  Half = 6;                        { the painter's box }
  DC: array[0..3] of Integer = (-1, 1, 0, 0);
  DR: array[0..3] of Integer = (0, 0, -1, 1);
var
  C, R, LastDC, LastDR: Integer;
  Time: Single;
  From: array[0..GW - 1, 0..GH - 1] of Integer;
  Path: array of Integer;
  Wanted: array[0..Cols - 1, 0..Rows - 1] of Boolean;

  function Free_(AC, AR: Integer): Boolean;
  begin
    Result := not L.BoxHits(AC * Step_, AR * Step_, Half, Half);
  end;

  procedure Go(ToC, ToR: Integer);
  var
    K: Integer;
  begin
    LastDC := ToC - C; LastDR := ToR - R;
    for K := 1 to Step_ do
      L.Brush(C * Step_ + LastDC * K, R * Step_ + LastDR * K, LastDC, LastDR);
    Time := Time + Step_ / L.PainterSpeed;
    C := ToC; R := ToR;
  end;

  function Beside(AC, AR: Integer): Boolean;
  var
    X, Y: Integer;
  begin
    for X := (AC * Step_ - 5) div Patch to (AC * Step_ + 5) div Patch do
      for Y := (AR * Step_ - 5) div Patch to (AR * Step_ + 5) div Patch do
        if L.Unpainted(X, Y) and Wanted[X div Sub, Y div Sub] then Exit(True);
    Result := False;
  end;

  { breadth first from where it stands; fills Path with the way there, last step first }
  function Nearest: Boolean;
  var
    Queue: array[0..GW * GH - 1] of Integer;
    Head, Tail, K, AC, AR, QC, QR: Integer;
  begin
    for AC := 0 to Cols - 1 do
      for AR := 0 to Rows - 1 do
        Wanted[AC, AR] := L.HasPaintArea(AC, AR) and not L.SquarePainted(AC, AR);
    FillChar(From, SizeOf(From), $FF);
    From[C, R] := R * GW + C;
    Queue[0] := R * GW + C;
    Head := 0; Tail := 1;
    while Head < Tail do
    begin
      QC := Queue[Head] mod GW; QR := Queue[Head] div GW;
      Inc(Head);
      if ((QC <> C) or (QR <> R)) and Beside(QC, QR) then
      begin
        SetLength(Path, 0);
        while (QC <> C) or (QR <> R) do
        begin
          SetLength(Path, Length(Path) + 1);
          Path[High(Path)] := QR * GW + QC;
          K := From[QC, QR];
          QC := K mod GW; QR := K div GW;
        end;
        Exit(True);
      end;
      for K := 0 to 3 do
      begin
        AC := QC + DC[K]; AR := QR + DR[K];
        if (AC < 0) or (AR < 0) or (AC >= GW) or (AR >= GH) then Continue;
        if (From[AC, AR] >= 0) or not Free_(AC, AR) then Continue;
        From[AC, AR] := QR * GW + QC;
        Queue[Tail] := AR * GW + AC;
        Inc(Tail);
      end;
    end;
    Result := False;
  end;

var
  I, K: Integer;
begin
  C := (L.StartC * Cell + Cell div 2) div Step_;
  R := (L.StartR * Cell + Cell div 2) div Step_;
  Time := 0;
  LastDC := 1; LastDR := 0;
  while (Time < 60) and Nearest do
  begin
    for I := High(Path) downto 0 do Go(Path[I] mod GW, Path[I] div GW);
    for K := 1 to BrushBehind div Step_ do
      if Free_(C + LastDC, R + LastDR) then Go(C + LastDC, R + LastDR);
  end;
  Result := Time;
end;

var
  L: TLevel;
  Lines: TStringList;
  N, I, C, R, NC, NR: Integer;
  Took: Single;

  { walk the painter from (X0, Y0) to (X1, Y1) a little at a time, as in play }
  procedure Walk(X0, Y0, X1, Y1: Single);
  var
    K, Steps: Integer;
  begin
    Steps := Round(Abs(X1 - X0) + Abs(Y1 - Y0));
    for K := 1 to Steps do
    begin
      L.Brush(X0 + (X1 - X0) * K / Steps, Y0 + (Y1 - Y0) * K / Steps, X1 - X0, Y1 - Y0);
      L.Dry(1 / 100);
    end;
  end;

  function At(PX, PY: Integer): TPaint;   { by pixel }
  begin
    Result := L.Paint[PX div Patch, PY div Patch];
  end;

begin
  { an area to paint from pixel 32 to 127 across and 0 to 31 down }
  L := TLevel.Parse(Map(['@.pppppp.T', '..pppppp']));
  Check((L.Total = 12 * Sub * Sub) and L.Barrier(9, 0) and L.Barrier(-1, 0) and not L.Barrier(8, 0), 'parse');
  Walk(16, 12, 160, 12);
  Check((At(64, 1) = ptCoated) and (At(64, 23) = ptCoated), 'a pass paints the width of the brush');
  Check(At(64, 25) = ptBare, 'and no more');
  Check(L.MissingCount = L.Total div 4, 'a quarter is still to do');
  Walk(160, 20, 16, 20);
  Check(L.MissingCount = 0, 'a second, overlapping pass the other way finishes');
  L.Dry(20);
  Check(L.DryCount = L.Total, 'all dry');
  Check(not L.Spoil(64 div Patch, 2, ptPaws), 'animals cannot harm dry paint');
  L.Free;

  { the brush follows the direction walked: going down it lies across, above the painter }
  L := TLevel.Parse(Map(['@.pppppp', '..pppppp']));
  L.Brush(48, 30, 0, 1);
  Check((At(37, 14) = ptCoated) and (At(59, 14) = ptCoated), 'brush across a downward walk');
  Check(At(48, 30) = ptBare, 'nothing under or ahead of the painter');
  L.Free;

  { a square counts with most of it painted; any mark on it spoils it }
  L := TLevel.Parse(Map(['@.pppppp', '..pppppp']));
  Walk(16, 12, 160, 12);
  Check(L.SquarePainted(3, 0) and not L.SquarePainted(3, 1), 'half a square is not enough');
  Walk(160, 20, 16, 20);
  Check((L.SquaresPainted = 12) and not L.Done, 'painted but wet');
  L.Dry(20);
  Check(L.Done, 'dries');
  for I := 0 to Sub - 1 do L.Paint[24 + I, 0] := ptBare;
  Check(L.SquareDry(3, 0), 'a sliver is forgiven');
  L.Paint[30, 8] := ptPaws;
  Check(not L.SquareDry(3, 1) and not L.Done, 'a paw print is not');
  L.Free;

  { going back over paint: dry is left alone, wet follows WetResets }
  L := TLevel.Parse(Map(['@.pppppp', '..pppppp']));
  Walk(16, 12, 160, 12);
  L.Dry(20);
  Check(L.IsDry(64 div Patch, 4), 'dry before');
  Walk(160, 12, 16, 12);
  Check(L.IsDry(64 div Patch, 4), 'still dry after walking back over it');
  L.Free;
  L := TLevel.Parse(Map(['@.pppppp', '..pppppp']));
  Walk(16, 12, 160, 12);
  L.Dry(5);
  Check(L.Stage(64 div Patch, 4) > 0, 'drying');
  Walk(160, 12, 16, 12);
  Check((L.Stage(64 div Patch, 4) = 0) = WetResets, 'painting over wet paint');
  L.Free;

  { finding a way round a wall: from left of it to right of it }
  L := TLevel.Parse(Map(['..#.', '@.#.', '....p']));
  C := 6; R := 6; I := 0;
  while L.StepToward(C, R, 14, 6, NC, NR) and (I < 100) do
  begin
    Check(L.Open(NC, NR) and (Abs(NC - C) + Abs(NR - R) = 1), 'a single open step');
    C := NC; R := NR;
    Inc(I);
  end;
  Check((C = 14) and (R = 6) and (I = 14), 'round the end of the wall by the shortest way: ' + IntToStr(I));
  Check(not L.Open(10, 6) and not L.StepToward(6, 6, 10, 6, NC, NR), 'no way into a wall');
  Check(L.NearestOpen(40, 24, C, R) and L.Open(C, R) and (Abs(C * Grain - 40) <= 12), 'beside the wall');
  L.Free;

  { where the painter fits, so does an animal: past a lone rock, through its own square }
  L := TLevel.Parse(Map(['@....p', '.....', '..R']));
  Check(L.Barrier(2, 2) and L.Open(10, 7), 'there is room in a rock''s square');
  L.Free;

  { barriers are slimmer than their squares, and neighbours of a kind join up }
  L := TLevel.Parse(Map(['@..##p', '.....', '.R']));
  Check(L.Solid(24, 40) and not L.Solid(17, 33) and not L.Solid(30, 46), 'a lone rock is a small lump');
  Check(L.Solid(63, 7) and L.Solid(64, 7), 'neighbouring walls join');
  Check(not L.Solid(56, 2) and not L.Solid(78, 7), 'a wall is thin, with a free end');
  Check(L.Solid(-1, 40) and L.Solid(40, Height), 'the edge of the world is solid');
  L.Free;

  { paint runs round a barrier standing in the area, but not under it }
  L := TLevel.Parse(Map(['@ppp', '.p#p', '.ppp']));
  Check(L.HasPaintArea(2, 1) and (L.Squares = 9), 'the square of a wall inside the area is painted too');
  Check((At(34, 18) = ptBare) and (At(40, 24) = ptNone), 'beside the wall, not under it');
  L.Free;

  Lines := TStringList.Create;
  N := 1;
  while FileExists(Format('assets/level%d.txt', [N])) do
  begin
    Lines.LoadFromFile(Format('assets/level%d.txt', [N]));
    L := TLevel.Parse(Lines.Text);
    Took := Bot(L);
    Check(L.SquaresPainted = L.Squares, Format('level %d: every square can be painted', [N]));
    WriteLn(Format('level %d: the bot paints it in %.1f s; with %.0f s to dry that is %.1f of %.0f s',
      [N, Took, L.DryTime, Took + L.DryTime, L.TimeLimit]));
    Check(Took + L.DryTime < L.TimeLimit * 0.8, Format('level %d: enough time, with a margin for the animals', [N]));
    L.Free;
    Inc(N);
  end;
  Check(N > 1, 'there is a level');
  Lines.Free;

  if Failed = 0 then WriteLn('all tests passed') else Halt(1);
end.
