{ The rules of the paint, with no drawing in them, so that they can be tested. }
unit ulevel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math;

const
  Cols = 40;
  Rows = 20;
  Cell = 16;                 { pixels: the grain of barriers and of the area's shape }
  Barriers = ['#', 'T', 'R'];

  { paint is kept in patches much finer than a square, so it lies exactly where the brush went }
  Sub = 8;                            { patches along a square's side }
  Patch = Cell div Sub;               { pixels }
  PCols = Cols * Sub;
  PRows = Rows * Sub;

  { barriers are much slimmer than their squares: walls are strips, bushes and rocks small lumps,
    and neighbours of a kind join up.  The rest of the square is open. }
  WallHalf = 3;                       { half a wall's thickness, pixels }
  LumpRadius = 5;                     { a bush or a rock }
  Width = Cols * Cell;                { the whole map in pixels }
  Height = Rows * Cell;

  { animals on foot find their way between points a few pixels apart, wherever a body the size of
    the painter's fits }
  Grain = 4;
  NodesX = Width div Grain;
  NodesY = Height div Grain;
  BodyHalf = 6;

  BrushBehind = 16;                   { from the painter's middle to the brush's }
  { True: the brush going over wet paint starts it drying again.  False (on trial): it is left alone. }
  WetResets = False;

type
  { ptNone: not to be painted.  The last three need another coat. }
  TPaint = (ptNone, ptBare, ptCoated, ptPaws, ptMess);

  TSpawn = record
    Kind: Char;
    C, R: Integer;
  end;

  TLevel = class
  private
    FSolid: array[0..Width - 1, 0..Height - 1] of Boolean;
    FArea: array[0..Cols - 1, 0..Rows - 1] of Boolean;   { squares with something to paint }
    FOpen: array[0..NodesX - 1, 0..NodesY - 1] of Boolean;
    procedure Shape;
  public
    Name: string;
    { all set by the level file }
    TimeLimit, DryTime: Single;
    PainterSpeed, CatSpeed, BirdSpeed: Single;   { pixels a second }
    BrushWide: Integer;       { across the round brush head, pixels }
    Cover: Integer;           { percent of a square that must be painted for it to count }
    Ground: array[0..Rows - 1] of string;   { '.' and barriers }
    Paint: array[0..PCols - 1, 0..PRows - 1] of TPaint;
    Age: array[0..PCols - 1, 0..PRows - 1] of Single;   { of the coat, or of the mark }
    StartC, StartR: Integer;
    Spawns: array of TSpawn;
    constructor Parse(const Text: string);
    { squares }
    function Barrier(C, R: Integer): Boolean;        { a square with a barrier in it }
    { pixels: is there barrier here, or the edge of the world? }
    function Solid(PX, PY: Integer): Boolean;
    function BoxHits(X, Y, HalfW, HalfH: Single): Boolean;
    function WetSquare(C, R: Integer): Boolean;      { any wet paint in it }
    { points, Grain pixels apart: can a body stand there?  the nearest such to a pixel; and the
      next one on a shortest way round the barriers (False when already there or no way) }
    function Open(X, Y: Integer): Boolean;
    function NearestOpen(PX, PY: Single; out X, Y: Integer): Boolean;
    function StepToward(X, Y, GoalX, GoalY: Integer; out NextX, NextY: Integer): Boolean;
    { patches }
    function IsWet(X, Y: Integer): Boolean;
    function IsDry(X, Y: Integer): Boolean;
    function Stage(X, Y: Integer): Integer;          { 0 wet, 1 tacky, 2 nearly dry, 3 dry }
    function Unpainted(X, Y: Integer): Boolean;      { bare or spoiled }
    { the brush on one patch: a fresh coat, to dry from the start.  True when it was needed. }
    function Coat(X, Y: Integer): Boolean;
    function Spoil(X, Y: Integer; Mark: TPaint): Boolean;   { only wet paint can be }
    { pixels: the brush of a painter at (PX, PY) walking in direction (DX, DY); patches filled }
    function Brush(PX, PY, DX, DY: Single): Integer;
    { pixels: marks left on wet paint; True if any showed }
    function Paw(PX, PY: Single): Boolean;
    function Mess(PX, PY: Single): Boolean;
    { squares: a square counts when Cover percent of it is painted and nothing has spoiled it }
    function HasPaintArea(C, R: Integer): Boolean;
    function SquarePainted(C, R: Integer): Boolean;
    function SquareDry(C, R: Integer): Boolean;
    function Squares: Integer;                       { to be painted }
    function SquaresPainted: Integer;
    function SquaresDry: Integer;
    function Done: Boolean;                          { every square counts and is dry }
    procedure Dry(Dt: Single);
    function Total: Integer;
    function DryCount: Integer;
    function MissingCount: Integer;                  { patches still needing paint }
  end;

implementation

constructor TLevel.Parse(const Text: string);
var
  Lines: TStringList;
  I, C, Row, SX, SY: Integer;
  S, Key, Value: string;
  InMap, Started: Boolean;
  Ch: Char;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := Text;
    InMap := False; Started := False;
    Row := 0;
    TimeLimit := 30;
    DryTime := 10;
    PainterSpeed := 180;
    CatSpeed := 40;
    BirdSpeed := 55;
    Cover := 75;
    BrushWide := 24;
    for I := 0 to Lines.Count - 1 do
    begin
      S := Trim(Lines[I]);
      if S = '' then Continue;
      if not InMap then
      begin
        if S[1] = '#' then Continue;
        if S = 'map' then
        begin
          InMap := True;
          Continue;
        end;
        Key := Copy(S, 1, Pos(' ', S + ' ') - 1);
        Value := Trim(Copy(S, Length(Key) + 1, MaxInt));
        if Key = 'name' then Name := Value
        else if Key = 'time' then TimeLimit := StrToInt(Value)
        else if Key = 'dry' then DryTime := StrToInt(Value)
        else if Key = 'painter' then PainterSpeed := StrToInt(Value)
        else if Key = 'cat' then CatSpeed := StrToInt(Value)
        else if Key = 'bird' then BirdSpeed := StrToInt(Value)
        else if Key = 'brush' then BrushWide := StrToInt(Value)
        else if Key = 'cover' then Cover := StrToInt(Value)
        else raise Exception.Create('level: unknown setting ' + Key);
        Continue;
      end;
      if (Row >= Rows) or (Length(S) <> Cols) then
        raise Exception.CreateFmt('level: the map must be %d rows of %d (line %d)', [Rows, Cols, I + 1]);
      Ground[Row] := StringOfChar('.', Cols);
      for C := 0 to Cols - 1 do
      begin
        Ch := S[C + 1];
        if Ch in Barriers then Ground[Row][C + 1] := Ch
        else if Ch = 'p' then
        begin
          for SX := 0 to Sub - 1 do
            for SY := 0 to Sub - 1 do
              Paint[C * Sub + SX, Row * Sub + SY] := ptBare;
        end
        else if Ch = '@' then
        begin
          StartC := C; StartR := Row;
          Started := True;
        end
        else if Ch <> '.' then
        begin
          SetLength(Spawns, Length(Spawns) + 1);
          Spawns[High(Spawns)].Kind := Ch;
          Spawns[High(Spawns)].C := C;
          Spawns[High(Spawns)].R := Row;
        end;
      end;
      Inc(Row);
    end;
    if Row <> Rows then raise Exception.Create('level: rows are missing from the map');
    if not Started then raise Exception.Create('level: no painter start (@)');
    Shape;
    if Total = 0 then raise Exception.Create('level: nothing to paint');
  finally
    Lines.Free;
  end;
end;

function InPatches(X, Y: Integer): Boolean;
begin
  Result := (X >= 0) and (Y >= 0) and (X < PCols) and (Y < PRows);
end;

function TLevel.Barrier(C, R: Integer): Boolean;
begin
  Result := (C < 0) or (R < 0) or (C >= Cols) or (R >= Rows) or (Ground[R][C + 1] in Barriers);
end;

{ Work out the barriers' outlines, and let the area run round those that stand within it
  (two or more of their neighbours are to be painted). }
procedure TLevel.Shape;
const
  DC: array[0..3] of Integer = (-1, 1, 0, 0);
  DR: array[0..3] of Integer = (0, 0, -1, 1);
var
  C, R, X, Y, I, Around: Integer;
  Kind: Char;
  Radius, PX, PY: Single;
  Hit: Boolean;
  Inside: array[0..Cols - 1, 0..Rows - 1] of Boolean;
begin
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
    begin
      Around := 0;
      for I := 0 to 3 do
        if (C + DC[I] >= 0) and (C + DC[I] < Cols) and (R + DR[I] >= 0) and (R + DR[I] < Rows) and
          (Paint[(C + DC[I]) * Sub, (R + DR[I]) * Sub] = ptBare) then Inc(Around);
      Inside[C, R] := Barrier(C, R) and (Around >= 2);
    end;

  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
    begin
      if not Barrier(C, R) then Continue;
      Kind := Ground[R][C + 1];
      if Kind = '#' then Radius := WallHalf else Radius := LumpRadius;
      for X := 0 to Cell - 1 do
        for Y := 0 to Cell - 1 do
        begin
          PX := X + 0.5 - Cell / 2;
          PY := Y + 0.5 - Cell / 2;
          Hit := Sqr(PX) + Sqr(PY) <= Sqr(Radius);
          { an arm out to each neighbour of the same kind }
          for I := 0 to 3 do
            if (C + DC[I] >= 0) and (C + DC[I] < Cols) and (R + DR[I] >= 0) and (R + DR[I] < Rows) and
              (Ground[R + DR[I]][C + DC[I] + 1] = Kind) and (PX * DC[I] + PY * DR[I] >= 0) and
              (Abs(PX * DR[I] - PY * DC[I]) <= Radius) then Hit := True;
          FSolid[C * Cell + X, R * Cell + Y] := Hit;
        end;
    end;

  { a patch is paintable unless the barrier covers all of it }
  for X := 0 to PCols - 1 do
    for Y := 0 to PRows - 1 do
    begin
      if Inside[X div Sub, Y div Sub] then
        if not (Solid(X * Patch, Y * Patch) and Solid(X * Patch + 1, Y * Patch) and
          Solid(X * Patch, Y * Patch + 1) and Solid(X * Patch + 1, Y * Patch + 1)) then
          Paint[X, Y] := ptBare;
      if Paint[X, Y] <> ptNone then FArea[X div Sub, Y div Sub] := True;
    end;

  for X := 0 to NodesX - 1 do
    for Y := 0 to NodesY - 1 do
      FOpen[X, Y] := not BoxHits(X * Grain, Y * Grain, BodyHalf, BodyHalf);
end;

function TLevel.Solid(PX, PY: Integer): Boolean;
begin
  Result := (PX < 0) or (PY < 0) or (PX >= Width) or (PY >= Height) or FSolid[PX, PY];
end;

function TLevel.BoxHits(X, Y, HalfW, HalfH: Single): Boolean;
var
  PX, PY: Integer;
begin
  for PX := Floor(X - HalfW) to Ceil(X + HalfW) - 1 do
    for PY := Floor(Y - HalfH) to Ceil(Y + HalfH) - 1 do
      if Solid(PX, PY) then Exit(True);
  Result := False;
end;

function TLevel.WetSquare(C, R: Integer): Boolean;
var
  X, Y: Integer;
begin
  for X := C * Sub to C * Sub + Sub - 1 do
    for Y := R * Sub to R * Sub + Sub - 1 do
      if IsWet(X, Y) then Exit(True);
  Result := False;
end;

function TLevel.Open(X, Y: Integer): Boolean;
begin
  Result := (X >= 0) and (Y >= 0) and (X < NodesX) and (Y < NodesY) and FOpen[X, Y];
end;

function TLevel.NearestOpen(PX, PY: Single; out X, Y: Integer): Boolean;
var
  AX, AY, CX, CY: Integer;
  D, Best: Single;
begin
  CX := Round(PX / Grain);
  CY := Round(PY / Grain);
  X := CX; Y := CY;
  Best := MaxSingle;
  for AX := CX - 4 to CX + 4 do
    for AY := CY - 4 to CY + 4 do
    begin
      D := Sqr(AX * Grain - PX) + Sqr(AY * Grain - PY);
      if (D < Best) and Open(AX, AY) then
      begin
        Best := D;
        X := AX; Y := AY;
      end;
    end;
  Result := Best < MaxSingle;
end;

{ a flood outwards from the goal until it reaches the walker }
function TLevel.StepToward(X, Y, GoalX, GoalY: Integer; out NextX, NextY: Integer): Boolean;
const
  DX: array[0..3] of Integer = (-1, 1, 0, 0);
  DY: array[0..3] of Integer = (0, 0, -1, 1);
var
  Seen: array[0..NodesX - 1, 0..NodesY - 1] of Boolean;
  Queue: array[0..NodesX * NodesY - 1] of Integer;
  Head, Tail, I, QX, QY, AX, AY: Integer;
begin
  NextX := X; NextY := Y;
  Result := False;
  if not Open(GoalX, GoalY) or ((X = GoalX) and (Y = GoalY)) then Exit;
  FillChar(Seen, SizeOf(Seen), 0);
  Queue[0] := GoalY * NodesX + GoalX;
  Seen[GoalX, GoalY] := True;
  Head := 0; Tail := 1;
  while Head < Tail do
  begin
    QX := Queue[Head] mod NodesX; QY := Queue[Head] div NodesX;
    Inc(Head);
    for I := 0 to 3 do
    begin
      AX := QX + DX[I]; AY := QY + DY[I];
      if (AX = X) and (AY = Y) then
      begin
        NextX := QX; NextY := QY;
        Exit(True);
      end;
      if not Open(AX, AY) or Seen[AX, AY] then Continue;
      Seen[AX, AY] := True;
      Queue[Tail] := AY * NodesX + AX;
      Inc(Tail);
    end;
  end;
end;

function TLevel.IsWet(X, Y: Integer): Boolean;
begin
  Result := InPatches(X, Y) and (Paint[X, Y] = ptCoated) and (Age[X, Y] < DryTime);
end;

function TLevel.IsDry(X, Y: Integer): Boolean;
begin
  Result := InPatches(X, Y) and (Paint[X, Y] = ptCoated) and (Age[X, Y] >= DryTime);
end;

function TLevel.Stage(X, Y: Integer): Integer;
begin
  if IsDry(X, Y) then Exit(3);
  Result := Trunc(3 * Age[X, Y] / DryTime);
end;

function TLevel.Unpainted(X, Y: Integer): Boolean;
begin
  Result := InPatches(X, Y) and (Paint[X, Y] in [ptBare, ptPaws, ptMess]);
end;

function TLevel.Coat(X, Y: Integer): Boolean;
begin
  Result := Unpainted(X, Y);
  { dry paint is always left alone; wet paint is too, unless WetResets }
  if Result or (WetResets and IsWet(X, Y)) then
  begin
    Paint[X, Y] := ptCoated;
    Age[X, Y] := 0;
  end;
end;

function TLevel.Spoil(X, Y: Integer; Mark: TPaint): Boolean;
begin
  Result := IsWet(X, Y);
  if not Result then Exit;
  Paint[X, Y] := Mark;
  Age[X, Y] := 0;
end;

function TLevel.Brush(PX, PY, DX, DY: Single): Integer;
var
  Len, BX, BY, Reach: Single;
  X, Y: Integer;
begin
  Result := 0;
  Len := Hypot(DX, DY);
  if Len = 0 then Exit;
  BX := PX - DX / Len * BrushBehind;
  BY := PY - DY / Len * BrushBehind;
  Reach := BrushWide / 2;
  { every patch whose middle is under the round brush head, so that strokes end and turn roundly }
  for X := Floor((BX - Reach) / Patch) to Floor((BX + Reach) / Patch) do
    for Y := Floor((BY - Reach) / Patch) to Floor((BY + Reach) / Patch) do
      if Sqr(X * Patch + Patch / 2 - BX) + Sqr(Y * Patch + Patch / 2 - BY) <= Sqr(Reach) then
        if Coat(X, Y) then Inc(Result);
end;

{ spoil the wet patches in an oval, Long pixels along (DX, DY) and Wide across }
function Oval(L: TLevel; PX, PY, DX, DY, Long, Wide: Single; Mark: TPaint): Boolean;
var
  X, Y: Integer;
  OX, OY, Reach: Single;
begin
  Result := False;
  Reach := Max(Long, Wide);
  for X := Floor((PX - Reach) / Patch) to Floor((PX + Reach) / Patch) do
    for Y := Floor((PY - Reach) / Patch) to Floor((PY + Reach) / Patch) do
    begin
      OX := X * Patch + Patch / 2 - PX;
      OY := Y * Patch + Patch / 2 - PY;
      if Sqr((OX * DX + OY * DY) / Long) + Sqr((OY * DX - OX * DY) / Wide) <= 1 then
        if L.Spoil(X, Y, Mark) then Result := True;
    end;
end;

function TLevel.Paw(PX, PY: Single): Boolean;
const
  ToeX: array[0..2] of Single = (-4, 0, 4);
  ToeY: array[0..2] of Single = (-2, -4, -2);
var
  I: Integer;
begin
  Result := Oval(Self, PX, PY + 2, 1, 0, 4, 3, ptPaws);
  for I := 0 to 2 do
    if Oval(Self, PX + ToeX[I], PY + ToeY[I], 1, 0, 1.8, 1.8, ptPaws) then Result := True;
end;

function TLevel.Mess(PX, PY: Single): Boolean;
var
  I: Integer;
  A: Single;
begin
  Result := Oval(Self, PX, PY, 1, 0, 8, 6, ptMess);
  for I := 0 to 5 do
  begin
    A := I * 2 * Pi / 6;
    if Oval(Self, PX + 11 * Cos(A), PY + 9 * Sin(A), 1, 0, 2.5, 2, ptMess) then Result := True;
  end;
end;

function TLevel.HasPaintArea(C, R: Integer): Boolean;
begin
  Result := FArea[C, R];
end;

{ how much of a square's paintable part is painted (or painted and dry), and whether it counts }
function Counts(L: TLevel; C, R: Integer; NeedDry: Boolean): Boolean;
var
  X, Y, N, All: Integer;
begin
  N := 0;
  All := 0;
  for X := C * Sub to C * Sub + Sub - 1 do
    for Y := R * Sub to R * Sub + Sub - 1 do
    begin
      if L.Paint[X, Y] = ptNone then Continue;
      Inc(All);
      case L.Paint[X, Y] of
        ptPaws, ptMess: Exit(False);   { one mark spoils the square }
        ptCoated: if not NeedDry or L.IsDry(X, Y) then Inc(N);
      end;
    end;
  Result := (All > 0) and (N * 100 >= L.Cover * All);
end;

function TLevel.SquarePainted(C, R: Integer): Boolean;
begin
  Result := Counts(Self, C, R, False);
end;

function TLevel.SquareDry(C, R: Integer): Boolean;
begin
  Result := Counts(Self, C, R, True);
end;

function TLevel.Squares: Integer;
var
  C, R: Integer;
begin
  Result := 0;
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
      if HasPaintArea(C, R) then Inc(Result);
end;

function TLevel.SquaresPainted: Integer;
var
  C, R: Integer;
begin
  Result := 0;
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
      if SquarePainted(C, R) then Inc(Result);
end;

function TLevel.SquaresDry: Integer;
var
  C, R: Integer;
begin
  Result := 0;
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
      if SquareDry(C, R) then Inc(Result);
end;

function TLevel.Done: Boolean;
begin
  Result := SquaresDry = Squares;
end;

procedure TLevel.Dry(Dt: Single);
var
  X, Y: Integer;
begin
  for X := 0 to PCols - 1 do
    for Y := 0 to PRows - 1 do
      if Age[X, Y] < DryTime then Age[X, Y] := Age[X, Y] + Dt;
end;

function TLevel.Total: Integer;
var
  X, Y: Integer;
begin
  Result := 0;
  for X := 0 to PCols - 1 do
    for Y := 0 to PRows - 1 do
      if Paint[X, Y] <> ptNone then Inc(Result);
end;

function TLevel.DryCount: Integer;
var
  X, Y: Integer;
begin
  Result := 0;
  for X := 0 to PCols - 1 do
    for Y := 0 to PRows - 1 do
      if IsDry(X, Y) then Inc(Result);
end;

function TLevel.MissingCount: Integer;
var
  X, Y: Integer;
begin
  Result := 0;
  for X := 0 to PCols - 1 do
    for Y := 0 to PRows - 1 do
      if Unpainted(X, Y) then Inc(Result);
end;

end.
