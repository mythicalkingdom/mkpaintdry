{ The rules of the paths and the paint, with no drawing in them, so that they can be tested. }
unit ulevel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Types;

const
  Cols = 40;
  Rows = 20;
  Cell = 16;                 { pixels: the width of a path, and the grain of the map }
  Scenery = ['#', 'T', 'R'];

  { paint is kept in patches much finer than a square, so it lies exactly where the brush went }
  Sub = 8;                            { patches along a square's side }
  Patch = Cell div Sub;               { pixels }
  PCols = Cols * Sub;
  PRows = Rows * Sub;

  Width = Cols * Cell;                { the whole map in pixels }
  Height = Rows * Cell;

  { scenery is slimmer than its square, and neighbours of a kind join up }
  WallHalf = 3;                       { half a wall's thickness, pixels }
  LumpRadius = 5;                     { a bush or a rock }

  { animals find their way between points a few pixels apart along the middles of the paths }
  Grain = 4;
  NodesX = Width div Grain;
  NodesY = Height div Grain;

  TrailBehind = 10;          { from the painter to the brush, measured back along the way walked }
  TrailKept = TrailBehind + 1;
  LateTurn = 5;              { pixels past a junction at which a turn is still taken }
  SignHalf = 2;              { walking points a wet paint sign closes on each side of itself }
  BodyHalf = 6;              { half the width of anyone on foot }
  WallWide = 2;              { pixels of wall outside the course's edge that stop them }

type
  { ptNone: not to be painted.  The last three need another coat. }
  TPaint = (ptNone, ptBare, ptCoated, ptPaws, ptMess);
  TWay = array of TPoint;

  TSpawn = record
    Kind: Char;
    C, R: Integer;
  end;

  TLevel = class
  private
    FSolid: array[0..Width - 1, 0..Height - 1] of Boolean;  { the scenery's outlines }
    FLane: array[0..Cols - 1, 0..Rows - 1] of Boolean;      { a path runs here }
    FPart: array[0..Cols - 1, 0..Rows - 1] of Integer;      { which piece of the job, -1 none }
    FParts: Integer;
    FOpen: array[0..NodesX - 1, 0..NodesY - 1] of Boolean;
    FTrailX, FTrailY: array[0..TrailKept - 1] of Single;    { where the painter has been }
    FTrailN: Integer;
    FGate: array[0..Cols - 1, 0..Rows - 1] of Boolean;    { a way through the fence }
    FBlocked: array[0..NodesX - 1, 0..NodesY - 1] of Byte;   { signs closing each point }
    procedure Close(X, Y, By: Integer);
    procedure ShapeScenery;
    procedure ShapePaths;
    procedure Enclose;
    function OnGate(PX, PY: Integer): Boolean;
    function OnYard(PX, PY: Integer): Boolean;
    function Mouth(C, R: Integer; out MC, MR: Integer): Boolean;
    function PathOn(C, R, DX, DY: Integer): Boolean;   { a way for the painter: paths and exits }
    procedure Divide;
    function OnLane(PX, PY: Integer): Boolean;
    function Finished(NeedDry: Boolean): Integer;
    function Dab(BX, BY: Single): Integer;
  public
    Name: string;
    { all set by the level file }
    TimeLimit: Single;        { to paint everything }
    DryTime: Single;          { for a coat to dry; it dries from the moment it is laid }
    TouchUp: Single;          { the same, for paint touched up while guarding }
    Lazy: Integer;            { percent of their speed the animals have while you paint }
    SignCount: Integer;       { wet paint signs to start with }
    Recharge: Single;         { seconds between uses of a tool }
    CatWalk: Single;          { seconds a cat walks before it sits down, give or take half }
    CatPause: Single;         { seconds it sits, give or take half }
    CatLook: Single;          { seconds it shows where it means to go before setting off }
    TrapTime: Single;         { seconds a cat stays put after being pushed into a sign }
    Guarding: Boolean;        { the second part: all painted, now keeping it until it is dry }
    Roam: Integer;            { percent of a cat's ideas that take it out on the grass }
    SignLife: Integer;        { seconds a sign stands before it falls apart; 0: for ever }
    Signs: array of record X, Y: Integer; MX, MY: Integer; Left: Single; end;   { walking point; pixel to take it from }
    Sniff: Integer;           { pixels from which an animal smells what it likes }
    MilkTime, BoneTime: Single;   { seconds a saucer, a bone, lasts }
    { baits set down: Kind 'm' milk or 'o' bone; Left: seconds of it left; HX, HY: where the
      painter got it, and where it returns to when finished }
    Baits: array of record Kind: Char; X, Y, Left, HX, HY: Single; end;
    { the course: the squares its paths span, and the gates in the fence one square outside }
    CourseL, CourseT, CourseR, CourseB: Integer;
    Gates: array of record C, R: Integer; end;
    PainterSpeed, CatSpeed, BirdSpeed, DogSpeed: Single;   { pixels a second }
    Shadow: Integer;               { how often in 100 the bird means to hang over the painter }
    BrushWide: Integer;       { across the round brush head, pixels }
    Cover: Integer;           { percent of a square that must be painted for it to count }
    Ground: array[0..Rows - 1] of string;   { '.' and scenery }
    Paint: array[0..PCols - 1, 0..PRows - 1] of TPaint;
    Left: array[0..PCols - 1, 0..PRows - 1] of Single;  { seconds until a coat is dry }
    StartC, StartR: Integer;
    Spawns: array of TSpawn;
    BrushX, BrushY, BrushDX, BrushDY: Single;    { the dragged brush, and its heading }
    constructor Parse(const Text: string);
    { pixels: is there scenery here? }
    function Solid(PX, PY: Integer): Boolean;

    { paths }
    function Way(C, R, DX, DY: Integer): Boolean;    { does the path go on that way? }
    function Ways(C, R: Integer): Integer;           { how many ways it does }
    function Junction(C, R: Integer): Boolean;       { anything but the middle of a stretch }
    { walk Dist pixels keeping to the paths; (DirX, DirY) is the way being walked and
      (WantX, WantY) the way asked for, taken at the next chance }
    procedure LaneMove(var X, Y: Single; var DirX, DirY: Integer; WantX, WantY: Integer; Dist: Single);
    { points, Grain pixels apart, along the paths: is one there?  the nearest to a pixel; and the
      next on a shortest way (False when already there or no way) }
    function Open(X, Y: Integer): Boolean;
    function Signed(X, Y: Integer): Boolean;         { path, but closed by a sign }
    function OnCourse(X, Y: Integer): Boolean;       { a point the painter can stand on }
    function InYard(X, Y: Integer): Boolean;         { out on the grass, beyond the wall }
    function ExitAt(C, R: Integer; out DX, DY: Integer): Boolean;   { a way out from this square }
    function YardFree(PX, PY: Single): Boolean;      { room to stand on the grass at a pixel? }
    function AnyReachable(X, Y: Integer; out GoalX, GoalY: Integer): Boolean;   { picked at random }
    function NearestOpen(PX, PY: Single; out X, Y: Integer): Boolean;
    function StepToward(X, Y, GoalX, GoalY: Integer; out NextX, NextY: Integer): Boolean;
    { every point of that way, the goal last; empty when there is none }
    function Route(X, Y, GoalX, GoalY: Integer): TWay;

    { wet paint signs: the painter passes them, animals on foot do not }
    function NearestSign(PX, PY, Reach: Single): Integer;     { -1 none }
    procedure DropSign(I: Integer);
    function AgeSigns(Dt: Single): Integer;                   { how many fell apart }
    function Smear(PX, PY, Long, Wide: Single): Boolean;      { a broad dirty mark on wet paint }
    procedure Harden(Speeds, Dog, Time: Single);   { scale the animals' pace and the clock }
    procedure PutBait(Kind: Char; PX, PY, HX, HY: Single);
    function NearestBait(Kind: Char; PX, PY: Single): Integer;    { within sniffing, -1 none }
    function TakeBait(PX, PY: Single; out Kind: Char; out HX, HY: Single): Boolean;   { picked up again }
    procedure Consume(I: Integer; Dt: Single);
    function TakeEmpty(I: Integer; out Kind: Char; out HX, HY: Single): Boolean;
    procedure PlaceSign(X, Y: Integer);
    procedure SetSign(PX, PY: Single);              { by the painter: across a gate if at one }
    function TakeSign(PX, PY: Single): Boolean;     { the one within reach of a pixel, if any }
    { everything is painted: from here it only has to stay clean until the last coat is dry }
    procedure StartGuard;
    function WetFor: Single;                        { seconds until all the paint laid is dry }
    function Pace: Single;                          { of the animals: 1 when guarding }

    { patches }
    function IsWet(X, Y: Integer): Boolean;
    function IsDry(X, Y: Integer): Boolean;
    function Stage(X, Y: Integer): Integer;          { 0 wet, 1 tacky, 2 nearly dry, 3 dry }
    function Unpainted(X, Y: Integer): Boolean;      { bare or spoiled }
    { the brush on one patch: a fresh coat, to dry from the start.  True when it was needed. }
    function Coat(X, Y: Integer): Boolean;
    function Spoil(X, Y: Integer; Mark: TPaint): Boolean;   { only wet paint can be }
    { the painter: along the paths, or, once through an exit, anywhere on the grass }
    procedure Walk(var X, Y: Single; var DirX, DirY: Integer; var Out_: Boolean;
      WantX, WantY: Integer; Dist: Single);
    { the brush dragged after a painter now at pixel (PX, PY); patches filled }
    function Drag(PX, PY: Single): Integer;
    { pixels: marks left on wet paint; True if any showed }
    function Paw(PX, PY: Single; Size: Single = 1): Boolean;
    function Mess(PX, PY: Single): Boolean;

    { squares of path: one counts when Cover percent of it is painted and nothing has spoiled it }
    function WetSquare(C, R: Integer): Boolean;      { any wet paint in it }
    function SquarePainted(C, R: Integer): Boolean;
    function SquareDry(C, R: Integer): Boolean;
    { the job is counted in parts: each stretch between junctions, and each junction, all of
      whose squares must count }
    function Parts: Integer;
    function PartsPainted: Integer;
    function PartsDry: Integer;
    function PartOf(C, R: Integer): Integer;
    function Clean: Boolean;    { every stretch would pass, though some paint may still be wet }
    function Done: Boolean;                          { every part is painted and dry }
    procedure Dry(Dt: Single);
    function Total: Integer;                         { patches }
    function DryCount: Integer;
    function MissingCount: Integer;                  { patches still needing paint }
  end;

implementation

const
  DC: array[0..3] of Integer = (-1, 1, 0, 0);
  DR: array[0..3] of Integer = (0, 0, -1, 1);

constructor TLevel.Parse(const Text: string);
var
  Lines: TStringList;
  I, C, Row: Integer;
  S, Key, Value: string;
  InMap, Started: Boolean;
  Ch: Char;

  procedure Spawn(AKind: Char);
  begin
    SetLength(Spawns, Length(Spawns) + 1);
    Spawns[High(Spawns)].Kind := AKind;
    Spawns[High(Spawns)].C := C;
    Spawns[High(Spawns)].R := Row;
  end;

begin
  Lines := TStringList.Create;
  try
    Lines.Text := Text;
    InMap := False; Started := False;
    Row := 0;
    TimeLimit := 40;
    DryTime := 20;
    TouchUp := 6;
    Lazy := 50;
    SignCount := 2;
    Recharge := 8;
    Roam := 25;
    Sniff := 220;
    MilkTime := 8;
    BoneTime := 8;
    DogSpeed := 45;
  Shadow := 70;
    CatWalk := 1;
    CatPause := 4;
    CatLook := 3;
    TrapTime := 5;
    PainterSpeed := 120;
    CatSpeed := 20;
    BirdSpeed := 55;
    Cover := 75;
    BrushWide := 18;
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
        else if Key = 'touchup' then TouchUp := StrToInt(Value)
        else if Key = 'lazy' then Lazy := StrToInt(Value)
        else if Key = 'signs' then SignCount := StrToInt(Value)
        else if Key = 'signlife' then SignLife := StrToInt(Value)
        else if Key = 'recharge' then Recharge := StrToInt(Value)
        else if Key = 'pause' then CatPause := StrToInt(Value)
        else if Key = 'walk' then CatWalk := StrToInt(Value)
        else if Key = 'look' then CatLook := StrToInt(Value)
        else if Key = 'roam' then Roam := StrToInt(Value)
        else if Key = 'sniff' then Sniff := StrToInt(Value)
        else if Key = 'milk' then MilkTime := StrToInt(Value)
        else if Key = 'bone' then BoneTime := StrToInt(Value)
        else if Key = 'dog' then DogSpeed := StrToInt(Value)
        else if Key = 'shadow' then Shadow := StrToInt(Value)
        else if Key = 'trapped' then TrapTime := StrToInt(Value)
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
        { the painter starts on a path; cats and tools are sorted out once the course is known }
        if Ch in ['p', '@'] then FLane[C, Row] := True;
        if Ch = 'x' then FGate[C, Row] := True
        else if Ch in Scenery then Ground[Row][C + 1] := Ch
        else if Ch = '@' then
        begin
          StartC := C; StartR := Row;
          Started := True;
        end
        else if (Ch <> '.') and (Ch <> 'p') then Spawn(Ch);
      end;
      Inc(Row);
    end;
    if Row <> Rows then raise Exception.Create('level: rows are missing from the map');
    if not Started then raise Exception.Create('level: no painter start (@)');
    Enclose;
    ShapeScenery;
    ShapePaths;
    Divide;
  finally
    Lines.Free;
  end;
end;

{ Find how far the course reaches, check the gates, and put cats that start within it on a path. }
procedure TLevel.Enclose;
var
  C, R, I, MC, MR: Integer;
begin
  CourseL := Cols; CourseT := Rows; CourseR := 0; CourseB := 0;
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
      if FLane[C, R] then
      begin
        CourseL := Min(CourseL, C); CourseR := Max(CourseR, C);
        CourseT := Min(CourseT, R); CourseB := Max(CourseB, R);
      end;
  for I := 0 to High(Spawns) do
    with Spawns[I] do
      if (Kind in ['c', 'g', 'd', 'a', 'k', 'h', 'z', 'y', 'n', 'm', 'o']) and (C >= CourseL) and (C <= CourseR) and (R >= CourseT) and
        (R <= CourseB) then FLane[C, R] := True;
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
      if FGate[C, R] then
      begin
        if not Mouth(C, R, MC, MR) then
          raise Exception.CreateFmt('level: the exit at column %d, row %d must be one square outside ' +
            'the course, next to a path', [C, R]);
        SetLength(Gates, Length(Gates) + 1);
        Gates[High(Gates)].C := C;
        Gates[High(Gates)].R := R;
      end;
end;

{ the path square a gate opens from }
function TLevel.Mouth(C, R: Integer; out MC, MR: Integer): Boolean;
begin
  MC := C; MR := R;
  if R = CourseT - 1 then MR := CourseT
  else if R = CourseB + 1 then MR := CourseB
  else if C = CourseL - 1 then MC := CourseL
  else if C = CourseR + 1 then MC := CourseR
  else Exit(False);
  Result := (MC >= 0) and (MR >= 0) and (MC < Cols) and (MR < Rows) and FLane[MC, MR] and
    (C > 0) and (R > 0) and (C < Cols - 1) and (R < Rows - 1);
end;

function TLevel.ExitAt(C, R: Integer; out DX, DY: Integer): Boolean;
var
  I, MC, MR: Integer;
begin
  DX := 0; DY := 0;
  for I := 0 to High(Gates) do
    if Mouth(Gates[I].C, Gates[I].R, MC, MR) and (MC = C) and (MR = R) then
    begin
      DX := Gates[I].C - C;
      DY := Gates[I].R - R;
      Exit(True);
    end;
  Result := False;
end;

{ on the way from a path's middle out through a gate }
function TLevel.OnGate(PX, PY: Integer): Boolean;
var
  I, MC, MR, GX, GY, AX, AY: Integer;
begin
  for I := 0 to High(Gates) do
  begin
    Mouth(Gates[I].C, Gates[I].R, MC, MR);
    GX := Gates[I].C * Cell + Cell div 2;
    GY := Gates[I].R * Cell + Cell div 2;
    AX := MC * Cell + Cell div 2;
    AY := MR * Cell + Cell div 2;
    { from the mouth to just past the far side of the gate's square }
    if (GX = AX) and (PX = GX) and (PY >= Min(AY, GY - Cell div 2)) and (PY <= Max(AY, GY + Cell div 2)) then Exit(True);
    if (GY = AY) and (PY = GY) and (PX >= Min(AX, GX - Cell div 2)) and (PX <= Max(AX, GX + Cell div 2)) then Exit(True);
  end;
  Result := False;
end;

function TLevel.OnYard(PX, PY: Integer): Boolean;
begin
  Result := (Length(Gates) > 0) and YardFree(PX, PY);
end;

{ a body there is clear of the walled course, of scenery and of the edge of the world }
function TLevel.YardFree(PX, PY: Single): Boolean;
var
  X, Y: Integer;
begin
  if (PX < BodyHalf) or (PY < BodyHalf) or (PX > Width - BodyHalf) or (PY > Height - BodyHalf) then
    Exit(False);
  if (PX + BodyHalf > CourseL * Cell - WallWide) and (PX - BodyHalf < (CourseR + 1) * Cell + WallWide) and
    (PY + BodyHalf > CourseT * Cell - WallWide) and (PY - BodyHalf < (CourseB + 1) * Cell + WallWide) then
    Exit(False);
  for X := Floor(PX - BodyHalf) to Ceil(PX + BodyHalf) - 1 do
    for Y := Floor(PY - BodyHalf) to Ceil(PY + BodyHalf) - 1 do
      if Solid(X, Y) then Exit(False);
  Result := True;
end;

function TLevel.PathOn(C, R, DX, DY: Integer): Boolean;
var
  AC, AR, MC, MR: Integer;
begin
  if Way(C, R, DX, DY) then Exit(True);
  AC := C + DX; AR := R + DY;
  if ((DX = 0) and (DY = 0)) or (C < 0) or (R < 0) or (C >= Cols) or (R >= Rows) or
    (AC < 0) or (AR < 0) or (AC >= Cols) or (AR >= Rows) then Exit(False);
  Result := (FGate[C, R] and Mouth(C, R, MC, MR) and (MC = AC) and (MR = AR)) or
    (FGate[AC, AR] and Mouth(AC, AR, MC, MR) and (MC = C) and (MR = R));
end;

procedure TLevel.Walk(var X, Y: Single; var DirX, DirY: Integer; var Out_: Boolean;
  WantX, WantY: Integer; Dist: Single);
var
  I, C, R, MC, MR, InX, InY: Integer;
  GX, GY: Single;

  procedure Step(var Pos: Single; Delta: Single; Across: Boolean);
  var
    D: Single;
    Ok: Boolean;
  begin
    while Delta <> 0 do
    begin
      D := Sign(Delta) * Min(1, Abs(Delta));
      if Across then Ok := YardFree(Pos + D, Y) else Ok := YardFree(X, Pos + D);
      if not Ok then Exit;
      Pos := Pos + D;
      Delta := Delta - D;
    end;
  end;

begin
  if (WantX = 0) and (WantY = 0) then Exit;
  if Out_ then
  begin
    { by an exit and heading in: step into line with it }
    for I := 0 to High(Gates) do
    begin
      Mouth(Gates[I].C, Gates[I].R, MC, MR);
      GX := Gates[I].C * Cell + Cell / 2;
      GY := Gates[I].R * Cell + Cell / 2;
      InX := MC - Gates[I].C;
      InY := MR - Gates[I].R;
      if (Hypot(X - GX, Y - GY) <= 7) and (WantX * InX + WantY * InY > 0) then
      begin
        X := GX; Y := GY;
        DirX := InX; DirY := InY;
        WantX := InX; WantY := InY;
        Out_ := False;
        Break;
      end;
    end;
    if Out_ then
    begin
      if (WantX <> 0) and (WantY <> 0) then Dist := Dist * Sqrt(0.5);
      Step(X, WantX * Dist, True);
      Step(Y, WantY * Dist, False);
      DirX := WantX; DirY := WantY;
      Exit;
    end;
  end;
  { two ways held at once: the one that would be a turn }
  if (WantX <> 0) and (WantY <> 0) then
    if DirX <> 0 then WantX := 0 else WantY := 0;
  { at the outer end of an exit, anything but back in takes him out on the grass }
  C := Floor(X / Cell); R := Floor(Y / Cell);
  if (C >= 0) and (R >= 0) and (C < Cols) and (R < Rows) and FGate[C, R] and
    (Abs(X - (C * Cell + Cell / 2)) < 0.01) and (Abs(Y - (R * Cell + Cell / 2)) < 0.01) then
  begin
    Mouth(C, R, MC, MR);
    if (WantX <> MC - C) or (WantY <> MR - R) then
    begin
      Out_ := True;
      Walk(X, Y, DirX, DirY, Out_, WantX, WantY, Dist);
      Exit;
    end;
  end;
  LaneMove(X, Y, DirX, DirY, WantX, WantY, Dist);
end;

function TLevel.OnCourse(X, Y: Integer): Boolean;
begin
  Result := (X >= 0) and (Y >= 0) and (X < NodesX) and (Y < NodesY) and OnLane(X * Grain, Y * Grain);
end;

function TLevel.InYard(X, Y: Integer): Boolean;
begin
  Result := (X >= 0) and (Y >= 0) and (X < NodesX) and (Y < NodesY) and OnYard(X * Grain, Y * Grain);
end;

function TLevel.AnyReachable(X, Y: Integer; out GoalX, GoalY: Integer): Boolean;
var
  Seen: array[0..NodesX - 1, 0..NodesY - 1] of Boolean;
  Queue: array[0..NodesX * NodesY - 1] of Integer;
  Head, Tail, I, QX, QY, AX, AY: Integer;
begin
  GoalX := X; GoalY := Y;
  if (X < 0) or (Y < 0) or (X >= NodesX) or (Y >= NodesY) then Exit(False);
  FillChar(Seen, SizeOf(Seen), 0);
  Seen[X, Y] := True;
  Queue[0] := Y * NodesX + X;
  Head := 0; Tail := 1;
  while Head < Tail do
  begin
    QX := Queue[Head] mod NodesX; QY := Queue[Head] div NodesX;
    Inc(Head);
    for I := 0 to 3 do
    begin
      AX := QX + DC[I]; AY := QY + DR[I];
      if not Open(AX, AY) or Seen[AX, AY] then Continue;
      Seen[AX, AY] := True;
      Queue[Tail] := AY * NodesX + AX;
      Inc(Tail);
    end;
  end;
  Result := Tail > 1;
  if not Result then Exit;
  I := Queue[1 + Random(Tail - 1)];
  GoalX := I mod NodesX; GoalY := I div NodesX;
end;

procedure TLevel.ShapeScenery;
var
  C, R, X, Y, I: Integer;
  Kind: Char;
  Radius, PX, PY: Single;
  Hit: Boolean;
begin
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
    begin
      Kind := Ground[R][C + 1];
      if not (Kind in Scenery) then Continue;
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
end;

{ Paths a square wide with rounded bends and ends, and the points along their middles. }
procedure TLevel.ShapePaths;
var
  C, R, X, Y, I: Integer;
  PX, PY: Single;
  Hit: Boolean;
begin
  for X := 0 to PCols - 1 do
    for Y := 0 to PRows - 1 do
    begin
      C := X div Sub; R := Y div Sub;
      if not FLane[C, R] then Continue;
      PX := (X mod Sub) * Patch + Patch / 2 - Cell / 2;
      PY := (Y mod Sub) * Patch + Patch / 2 - Cell / 2;
      Hit := Sqr(PX) + Sqr(PY) <= Sqr(Cell / 2);
      for I := 0 to 3 do
        if Way(C, R, DC[I], DR[I]) and (PX * DC[I] + PY * DR[I] >= 0) then Hit := True;
      if Hit then Paint[X, Y] := ptBare;
    end;
  for X := 0 to NodesX - 1 do
    for Y := 0 to NodesY - 1 do
      FOpen[X, Y] := OnLane(X * Grain, Y * Grain) or OnGate(X * Grain, Y * Grain) or
        OnYard(X * Grain, Y * Grain);
end;

{ on the middle line of a path? }
function TLevel.OnLane(PX, PY: Integer): Boolean;
var
  C, R, LX, LY: Integer;
begin
  C := PX div Cell; R := PY div Cell;
  if (C >= Cols) or (R >= Rows) or not FLane[C, R] then Exit(False);
  LX := PX mod Cell - Cell div 2;
  LY := PY mod Cell - Cell div 2;
  Result := ((LX = 0) and (LY = 0)) or ((LY = 0) and Way(C, R, Sign(LX), 0)) or
    ((LX = 0) and Way(C, R, 0, Sign(LY)));
end;

function TLevel.Way(C, R, DX, DY: Integer): Boolean;
begin
  Result := ((DX <> 0) or (DY <> 0)) and (C >= 0) and (R >= 0) and (C < Cols) and (R < Rows) and
    (C + DX >= 0) and (R + DY >= 0) and (C + DX < Cols) and (R + DY < Rows) and
    FLane[C, R] and FLane[C + DX, R + DY];
end;

function TLevel.Ways(C, R: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to 3 do
    if Way(C, R, DC[I], DR[I]) then Inc(Result);
end;

function TLevel.Junction(C, R: Integer): Boolean;
begin
  Result := Ways(C, R) <> 2;
end;

{ number the parts of the job }
procedure TLevel.Divide;
var
  C, R: Integer;

  procedure Spread(AC, AR: Integer);
  var
    I: Integer;
  begin
    if (FPart[AC, AR] >= 0) or Junction(AC, AR) then Exit;
    FPart[AC, AR] := FParts;
    for I := 0 to 3 do
      if Way(AC, AR, DC[I], DR[I]) then Spread(AC + DC[I], AR + DR[I]);
  end;

begin
  FillChar(FPart, SizeOf(FPart), $FF);
  FParts := 0;
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
    begin
      if not FLane[C, R] or (FPart[C, R] >= 0) then Continue;
      if Junction(C, R) then FPart[C, R] := FParts else Spread(C, R);
      Inc(FParts);
    end;
end;

function TLevel.Solid(PX, PY: Integer): Boolean;
begin
  Result := (PX >= 0) and (PY >= 0) and (PX < Width) and (PY < Height) and FSolid[PX, PY];
end;

procedure TLevel.LaneMove(var X, Y: Single; var DirX, DirY: Integer; WantX, WantY: Integer;
  Dist: Single);
var
  C, R, BackC, BackR, Turns: Integer;
  D, ToNext, Past: Single;

  procedure Head(AX, AY: Integer);
  begin
    DirX := AX; DirY := AY;
  end;

begin
  if (WantX = 0) and (WantY = 0) then Exit;
  Turns := 0;
  while (Dist > 0.001) and (Turns < 8) do
  begin
    Inc(Turns);
    C := Floor(X / Cell);
    R := Floor(Y / Cell);
    if (Abs(X - (C * Cell + Cell / 2)) < 0.01) and (Abs(Y - (R * Cell + Cell / 2)) < 0.01) then
    begin
      if PathOn(C, R, WantX, WantY) then Head(WantX, WantY)
      else if not PathOn(C, R, DirX, DirY) then
      begin
        { round a bend without being asked; at a junction, wait to be told }
        if Junction(C, R) or ((DirX = 0) and (DirY = 0)) then Exit;
        { having just come in by an exit, he waits to be told too }
        if (C - DirX >= 0) and (R - DirY >= 0) and (C - DirX < Cols) and (R - DirY < Rows) and
          FGate[C - DirX, R - DirY] then Exit;
        if (DirX <> 0) and Way(C, R, 0, -1) then Head(0, -1)
        else if (DirX <> 0) and Way(C, R, 0, 1) then Head(0, 1)
        else if (DirY <> 0) and Way(C, R, -1, 0) then Head(-1, 0)
        else if (DirY <> 0) and Way(C, R, 1, 0) then Head(1, 0)
        else Exit;
      end;
      ToNext := Cell;
    end
    else
    begin
      if (WantX = -DirX) and (WantY = -DirY) then Head(WantX, WantY);
      { how far to the middle of the next square along }
      if DirX > 0 then ToNext := Ceil((X - Cell / 2) / Cell) * Cell + Cell / 2 - X
      else if DirX < 0 then ToNext := X - (Floor((X - Cell / 2) / Cell) * Cell + Cell / 2)
      else if DirY > 0 then ToNext := Ceil((Y - Cell / 2) / Cell) * Cell + Cell / 2 - Y
      else ToNext := Y - (Floor((Y - Cell / 2) / Cell) * Cell + Cell / 2);
      { asked to turn just too late: step back and take it }
      Past := Cell - ToNext;
      if (WantX * DirX + WantY * DirY = 0) and (Past <= LateTurn) then
      begin
        BackC := Floor((X - DirX * Past) / Cell);
        BackR := Floor((Y - DirY * Past) / Cell);
        if PathOn(BackC, BackR, WantX, WantY) then
        begin
          X := BackC * Cell + Cell / 2;
          Y := BackR * Cell + Cell / 2;
          Continue;
        end;
      end;
    end;
    D := Min(Dist, ToNext);
    X := X + DirX * D;
    Y := Y + DirY * D;
    Dist := Dist - D;
  end;
end;

function TLevel.Open(X, Y: Integer): Boolean;
begin
  Result := (X >= 0) and (Y >= 0) and (X < NodesX) and (Y < NodesY) and FOpen[X, Y] and
    (FBlocked[X, Y] = 0);
end;

function TLevel.Signed(X, Y: Integer): Boolean;
begin
  Result := (X >= 0) and (Y >= 0) and (X < NodesX) and (Y < NodesY) and FOpen[X, Y] and
    (FBlocked[X, Y] > 0);
end;

procedure TLevel.Close(X, Y, By: Integer);
var
  AX, AY: Integer;
begin
  for AX := X - SignHalf to X + SignHalf do
    for AY := Y - SignHalf to Y + SignHalf do
      if (Abs(AX - X) + Abs(AY - Y) <= SignHalf) and (AX >= 0) and (AY >= 0) and (AX < NodesX) and
        (AY < NodesY) then Inc(FBlocked[AX, AY], By);
end;

procedure TLevel.PlaceSign(X, Y: Integer);
begin
  SetLength(Signs, Length(Signs) + 1);
  Signs[High(Signs)].X := X;
  Signs[High(Signs)].Y := Y;
  Signs[High(Signs)].MX := X * Grain;
  Signs[High(Signs)].MY := Y * Grain;
  Signs[High(Signs)].Left := SignLife;
  Close(X, Y, 1);
end;

procedure TLevel.Harden(Speeds, Dog, Time: Single);
begin
  CatSpeed := CatSpeed * Speeds;
  BirdSpeed := BirdSpeed * Speeds;
  DogSpeed := DogSpeed * Dog;
  TimeLimit := Round(TimeLimit * Time);
end;

procedure TLevel.PutBait(Kind: Char; PX, PY, HX, HY: Single);
var
  N: Integer;
begin
  N := Length(Baits);
  SetLength(Baits, N + 1);
  Baits[N].Kind := Kind;
  Baits[N].X := PX; Baits[N].Y := PY;
  Baits[N].HX := HX; Baits[N].HY := HY;
  if Kind = 'o' then Baits[N].Left := BoneTime else Baits[N].Left := MilkTime;
end;

function TLevel.NearestBait(Kind: Char; PX, PY: Single): Integer;
var
  I: Integer;
  D, Best: Single;
begin
  Result := -1;
  Best := Sniff;
  for I := 0 to High(Baits) do
  begin
    D := Hypot(Baits[I].X - PX, Baits[I].Y - PY);
    if (Baits[I].Kind = Kind) and (Baits[I].Left > 0) and (D <= Best) then
    begin
      Best := D;
      Result := I;
    end;
  end;
end;

function TLevel.TakeBait(PX, PY: Single; out Kind: Char; out HX, HY: Single): Boolean;
var
  I, J: Integer;
begin
  Kind := #0; HX := 0; HY := 0;
  for I := 0 to High(Baits) do
    if (Baits[I].Left > 0) and (Hypot(Baits[I].X - PX, Baits[I].Y - PY) <= 10) then
    begin
      Kind := Baits[I].Kind;
      HX := Baits[I].HX; HY := Baits[I].HY;
      for J := I to High(Baits) - 1 do Baits[J] := Baits[J + 1];
      SetLength(Baits, Length(Baits) - 1);
      Exit(True);
    end;
  Result := False;
end;

function TLevel.TakeEmpty(I: Integer; out Kind: Char; out HX, HY: Single): Boolean;
var
  J: Integer;
begin
  Kind := #0; HX := 0; HY := 0;
  Result := (I >= 0) and (I <= High(Baits)) and (Baits[I].Left <= 0);
  if not Result then Exit;
  Kind := Baits[I].Kind;
  HX := Baits[I].HX; HY := Baits[I].HY;
  for J := I to High(Baits) - 1 do Baits[J] := Baits[J + 1];
  SetLength(Baits, Length(Baits) - 1);
end;

procedure TLevel.Consume(I: Integer; Dt: Single);
begin
  if (I >= 0) and (I <= High(Baits)) then Baits[I].Left := Baits[I].Left - Dt;
end;

{ standing at a gate's mouth the sign goes across the gate, leaving the path clear }
procedure TLevel.SetSign(PX, PY: Single);
var
  I, MC, MR, X, Y: Integer;
  AX, AY: Single;
begin
  for I := 0 to High(Gates) do
  begin
    Mouth(Gates[I].C, Gates[I].R, MC, MR);
    AX := MC * Cell + Cell / 2;
    AY := MR * Cell + Cell / 2;
    X := (Gates[I].C * Cell + Cell div 2) div Grain;
    Y := (Gates[I].R * Cell + Cell div 2) div Grain;
    if (Hypot(AX - PX, AY - PY) <= 6) and Open(X, Y) then
    begin
      PlaceSign(X, Y);
      Signs[High(Signs)].MX := Round(AX);
      Signs[High(Signs)].MY := Round(AY);
      Exit;
    end;
  end;
  if NearestOpen(PX, PY, X, Y) then PlaceSign(X, Y);
end;

function TLevel.NearestSign(PX, PY, Reach: Single): Integer;
var
  I: Integer;
  D: Single;
begin
  Result := -1;
  for I := 0 to High(Signs) do
  begin
    D := Hypot(Signs[I].X * Grain - PX, Signs[I].Y * Grain - PY);
    if D <= Reach then
    begin
      Reach := D;
      Result := I;
    end;
  end;
end;

procedure TLevel.DropSign(I: Integer);
var
  J: Integer;
begin
  if (I < 0) or (I > High(Signs)) then Exit;
  Close(Signs[I].X, Signs[I].Y, -1);
  for J := I to High(Signs) - 1 do Signs[J] := Signs[J + 1];
  SetLength(Signs, Length(Signs) - 1);
end;

function TLevel.AgeSigns(Dt: Single): Integer;
var
  I: Integer;
begin
  Result := 0;
  if SignLife <= 0 then Exit;
  for I := High(Signs) downto 0 do
  begin
    Signs[I].Left := Signs[I].Left - Dt;
    if Signs[I].Left <= 0 then
    begin
      DropSign(I);
      Inc(Result);
    end;
  end;
end;

function TLevel.TakeSign(PX, PY: Single): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(Signs) do
    if (Hypot(Signs[I].X * Grain - PX, Signs[I].Y * Grain - PY) <= 12) or
      (Hypot(Signs[I].MX - PX, Signs[I].MY - PY) <= 6) then
    begin
      DropSign(I);
      Exit(True);
    end;
  Result := False;
end;

procedure TLevel.StartGuard;
begin
  Guarding := True;
end;

function TLevel.WetFor: Single;
var
  X, Y: Integer;
begin
  Result := 0;
  for X := 0 to PCols - 1 do
    for Y := 0 to PRows - 1 do
      if Paint[X, Y] = ptCoated then Result := Max(Result, Left[X, Y]);
end;

function TLevel.Pace: Single;
begin
  if Guarding then Result := 1 else Result := Lazy / 100;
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
      AX := QX + DC[I]; AY := QY + DR[I];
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

function TLevel.Route(X, Y, GoalX, GoalY: Integer): TWay;
var
  Towards: array[0..NodesX * NodesY - 1] of Integer;   { the next point on the way to the goal }
  Queue: array[0..NodesX * NodesY - 1] of Integer;
  Head, Tail, I, QX, QY, AX, AY, At, N: Integer;
begin
  Result := nil;
  if not Open(GoalX, GoalY) or (X < 0) or (Y < 0) or (X >= NodesX) or (Y >= NodesY) then Exit;
  FillChar(Towards, SizeOf(Towards), $FF);
  At := GoalY * NodesX + GoalX;   { once: FPC's aarch64 code trips on it repeated }
  Towards[At] := At;
  Queue[0] := At;
  Head := 0; Tail := 1;
  while Head < Tail do
  begin
    QX := Queue[Head] mod NodesX; QY := Queue[Head] div NodesX;
    Inc(Head);
    for I := 0 to 3 do
    begin
      AX := QX + DC[I]; AY := QY + DR[I];
      if (AX = X) and (AY = Y) then
      begin
        At := QY * NodesX + QX;
        N := 0;
        repeat
          SetLength(Result, N + 1);
          Result[N] := Point(At mod NodesX, At div NodesX);
          Inc(N);
          if At = Towards[At] then Exit;
          At := Towards[At];
        until False;
      end;
      if not Open(AX, AY) or (Towards[AY * NodesX + AX] >= 0) then Continue;
      Towards[AY * NodesX + AX] := QY * NodesX + QX;
      Queue[Tail] := AY * NodesX + AX;
      Inc(Tail);
    end;
  end;
end;

function InPatches(X, Y: Integer): Boolean;
begin
  Result := (X >= 0) and (Y >= 0) and (X < PCols) and (Y < PRows);
end;

function TLevel.IsWet(X, Y: Integer): Boolean;
begin
  Result := InPatches(X, Y) and (Paint[X, Y] = ptCoated) and (Left[X, Y] > 0);
end;

function TLevel.IsDry(X, Y: Integer): Boolean;
begin
  Result := InPatches(X, Y) and (Paint[X, Y] = ptCoated) and (Left[X, Y] <= 0);
end;

function TLevel.Stage(X, Y: Integer): Integer;
begin
  { the colour says how soon it will be safe, in thirds of a coat's drying time }
  if IsDry(X, Y) or (Paint[X, Y] <> ptCoated) then Exit(3);
  Result := EnsureRange(Trunc(3 * (1 - Left[X, Y] / DryTime)), 0, 2);
end;

function TLevel.Unpainted(X, Y: Integer): Boolean;
begin
  Result := InPatches(X, Y) and (Paint[X, Y] in [ptBare, ptPaws, ptMess]);
end;

function TLevel.Coat(X, Y: Integer): Boolean;
begin
  Result := Unpainted(X, Y);
  { painted squares are left alone, wet or dry }
  if Result then
  begin
    Paint[X, Y] := ptCoated;
    if Guarding then Left[X, Y] := TouchUp else Left[X, Y] := DryTime;
  end;
end;

function TLevel.Spoil(X, Y: Integer; Mark: TPaint): Boolean;
begin
  Result := IsWet(X, Y);
  if not Result then Exit;
  Paint[X, Y] := Mark;
end;

{ every patch whose middle is under the round brush head, so that strokes end and turn roundly }
function TLevel.Dab(BX, BY: Single): Integer;
var
  X, Y: Integer;
  Reach: Single;
begin
  Result := 0;
  Reach := BrushWide / 2;
  for X := Floor((BX - Reach) / Patch) to Floor((BX + Reach) / Patch) do
    for Y := Floor((BY - Reach) / Patch) to Floor((BY + Reach) / Patch) do
      if Sqr(X * Patch + Patch / 2 - BX) + Sqr(Y * Patch + Patch / 2 - BY) <= Sqr(Reach) then
        if Coat(X, Y) then Inc(Result);
end;

{ the trail is kept a pixel apart, so its oldest point is TrailBehind pixels back round any bend }
function TLevel.Drag(PX, PY: Single): Integer;
var
  Len, LX, LY: Single;
  Oldest: Integer;

  procedure Keep(AX, AY: Single);
  begin
    FTrailX[FTrailN mod TrailKept] := AX;
    FTrailY[FTrailN mod TrailKept] := AY;
    Inc(FTrailN);
  end;

begin
  Result := 0;
  if FTrailN = 0 then Keep(PX, PY);
  repeat
    LX := FTrailX[(FTrailN - 1) mod TrailKept];
    LY := FTrailY[(FTrailN - 1) mod TrailKept];
    Len := Hypot(PX - LX, PY - LY);
    if Len < 1 then Break;
    Keep(LX + (PX - LX) / Len, LY + (PY - LY) / Len);
    Oldest := Max(0, FTrailN - TrailKept);
    BrushX := FTrailX[Oldest mod TrailKept];
    BrushY := FTrailY[Oldest mod TrailKept];
    BrushDX := FTrailX[Min(FTrailN - 1, Oldest + 4) mod TrailKept] - BrushX;
    BrushDY := FTrailY[Min(FTrailN - 1, Oldest + 4) mod TrailKept] - BrushY;
    Inc(Result, Dab(BrushX, BrushY));
  until False;
  { the end of a blind path gets painted by standing on it }
  if Ways(Floor(PX / Cell), Floor(PY / Cell)) = 1 then Inc(Result, Dab(PX, PY));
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

function TLevel.Paw(PX, PY: Single; Size: Single): Boolean;
const
  ToeX: array[0..2] of Single = (-3, 0, 3);
  ToeY: array[0..2] of Single = (-5, -7, -5);
var
  I: Integer;
begin
  Result := Oval(Self, PX, PY - 2, 1, 0, 2.5 * Size, 2 * Size, ptPaws);
  for I := 0 to 2 do
    if Oval(Self, PX + ToeX[I] * Size, PY - 2 + (ToeY[I] + 2) * Size, 1, 0, 1.4 * Size, 1.4 * Size, ptPaws) then
      Result := True;
end;

function TLevel.Smear(PX, PY, Long, Wide: Single): Boolean;
begin
  Result := Oval(Self, PX, PY, 1, 0, Long, Wide, ptPaws);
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

function TLevel.WetSquare(C, R: Integer): Boolean;
var
  X, Y: Integer;
begin
  for X := C * Sub to C * Sub + Sub - 1 do
    for Y := R * Sub to R * Sub + Sub - 1 do
      if IsWet(X, Y) then Exit(True);
  Result := False;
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

function TLevel.PartOf(C, R: Integer): Integer;
begin
  Result := FPart[C, R];
end;

function TLevel.Parts: Integer;
begin
  Result := FParts;
end;

{ parts all of whose squares count }
function TLevel.Finished(NeedDry: Boolean): Integer;
var
  Bad: array of Boolean;
  C, R, I: Integer;
  Ok: Boolean;
begin
  SetLength(Bad, FParts);
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
      if FPart[C, R] >= 0 then
      begin
        if NeedDry then Ok := SquareDry(C, R) else Ok := SquarePainted(C, R);
        if not Ok then Bad[FPart[C, R]] := True;
      end;
  Result := 0;
  for I := 0 to FParts - 1 do
    if not Bad[I] then Inc(Result);
end;

function TLevel.PartsPainted: Integer;
begin
  Result := Finished(False);
end;

function TLevel.PartsDry: Integer;
begin
  Result := Finished(True);
end;

function TLevel.Done: Boolean;
begin
  { a square counts with most of it dry, but the job is not over while any of it is wet }
  Result := Clean and (WetFor <= 0);
end;

function TLevel.Clean: Boolean;
begin
  Result := Guarding and (PartsDry = Parts);
end;

procedure TLevel.Dry(Dt: Single);
var
  X, Y: Integer;
begin
  for X := 0 to PCols - 1 do
    for Y := 0 to PRows - 1 do
      if Left[X, Y] > 0 then Left[X, Y] := Left[X, Y] - Dt;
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
