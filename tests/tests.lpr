{ Checks of the path and paint rules and of the level files.  Run with tools/test.sh. }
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
  Result := 'time 40' + LineEnding + 'dry 20' + LineEnding + 'touchup 6' + LineEnding + 'map' + LineEnding;
  for I := 0 to Rows - 1 do
  begin
    if I <= High(Top) then S := Top[I] else S := '';
    Result := Result + S + StringOfChar('.', Cols - Length(S)) + LineEnding;
  end;
end;

{ A plain painter with no animals about: walk to the nearest path not yet painted, carry on a
  little so that the brush, trailing, gets there, and again.  Returns the seconds taken.
  A person should do better; a level this bot cannot finish in time is too hard. }
function Bot(L: TLevel): Single;
const
  DC: array[0..3] of Integer = (-1, 1, 0, 0);
  DR: array[0..3] of Integer = (0, 0, -1, 1);
var
  C, R, LastDC, LastDR: Integer;       { in the level's walking points }
  Time: Single;
  From: array[0..NodesX - 1, 0..NodesY - 1] of Integer;
  Path: array of Integer;

  procedure Go(ToC, ToR: Integer);
  var
    K: Integer;
  begin
    LastDC := ToC - C; LastDR := ToR - R;
    for K := 1 to Grain do L.Drag(C * Grain + LastDC * K, R * Grain + LastDR * K);
    Time := Time + Grain / L.PainterSpeed;
    C := ToC; R := ToR;
  end;

  function Beside(AC, AR: Integer): Boolean;
  var
    X, Y: Integer;
  begin
    for X := (AC * Grain - 5) div Patch to (AC * Grain + 5) div Patch do
      for Y := (AR * Grain - 5) div Patch to (AR * Grain + 5) div Patch do
        if L.Unpainted(X, Y) and not L.SquarePainted(X div Sub, Y div Sub) then Exit(True);
    Result := False;
  end;

  { breadth first from where it stands; fills Path with the way there, last step first }
  function Nearest: Boolean;
  var
    Queue: array[0..NodesX * NodesY - 1] of Integer;
    Head, Tail, K, AC, AR, QC, QR: Integer;
  begin
    FillChar(From, SizeOf(From), $FF);
    From[C, R] := R * NodesX + C;
    Queue[0] := R * NodesX + C;
    Head := 0; Tail := 1;
    while Head < Tail do
    begin
      QC := Queue[Head] mod NodesX; QR := Queue[Head] div NodesX;
      Inc(Head);
      if ((QC <> C) or (QR <> R)) and Beside(QC, QR) then
      begin
        SetLength(Path, 0);
        while (QC <> C) or (QR <> R) do
        begin
          SetLength(Path, Length(Path) + 1);
          Path[High(Path)] := QR * NodesX + QC;
          K := From[QC, QR];
          QC := K mod NodesX; QR := K div NodesX;
        end;
        Exit(True);
      end;
      for K := 0 to 3 do
      begin
        AC := QC + DC[K]; AR := QR + DR[K];
        if not L.OnCourse(AC, AR) or (From[AC, AR] >= 0) then Continue;
        From[AC, AR] := QR * NodesX + QC;
        Queue[Tail] := AR * NodesX + AC;
        Inc(Tail);
      end;
    end;
    Result := False;
  end;

var
  I, K: Integer;
begin
  C := (L.StartC * Cell + Cell div 2) div Grain;
  R := (L.StartR * Cell + Cell div 2) div Grain;
  Time := 0;
  LastDC := 1; LastDR := 0;
  while (Time < 90) and Nearest do
  begin
    for I := High(Path) downto 0 do Go(Path[I] mod NodesX, Path[I] div NodesX);
    for K := 1 to TrailBehind div Grain + 1 do
      if L.OnCourse(C + LastDC, R + LastDR) then Go(C + LastDC, R + LastDR)
      else if L.OnCourse(C + LastDR, R + LastDC) then Go(C + LastDR, R + LastDC)
      else if L.OnCourse(C - LastDR, R - LastDC) then Go(C - LastDR, R - LastDC);
  end;
  Result := Time;
end;

{ a ring with a bar across it: two junctions, three stretches }
function Ring: TLevel;
begin
  Result := TLevel.Parse(Map(['@pppppp', 'p..p..p', 'p..p..p', 'ppppppp', '', 'R.TT']));
end;

var
  L: TLevel;
  Lines: TStringList;
  Bait: Char;
  Outside: Boolean;
  N, I, C, R, NC, NR, DirX, DirY: Integer;
  PX, PY, Took: Single;

  { walk the painter along the top row from pixel X0 to X1, as in play }
  procedure Walk(X0, X1: Integer);
  var
    K: Integer;
  begin
    for K := 0 to Abs(X1 - X0) do L.Drag(X0 + K * Ord(X1 > X0) - K * Ord(X1 < X0), 8);
  end;

begin
  L := Ring;
  Check(L.Parts = 5, 'junctions and stretches: ' + IntToStr(L.Parts));
  Check(L.Junction(3, 0) and L.Junction(3, 3) and not L.Junction(0, 0), 'a bend is not a junction');
  Check((L.PartOf(1, 0) = L.PartOf(0, 3)) and (L.PartOf(1, 0) <> L.PartOf(4, 0)), 'a stretch runs round bends');
  Check(L.Open(2, 2) and L.Open(4, 2) and L.Open(2, 4), 'on the middle line');
  Check(not L.Open(4, 4), 'not between paths');
  Check(L.Solid(8, 88) and not L.Solid(0, 80) and L.Solid(48, 88), 'scenery is small, and joins up');

  { walking: keeps the line, stops at a junction with no way on, follows bends }
  PX := 8; PY := 8; DirX := 0; DirY := 0;
  L.LaneMove(PX, PY, DirX, DirY, 1, 0, 48);
  Check((PX = 56) and (PY = 8), 'along the top');
  L.LaneMove(PX, PY, DirX, DirY, 0, 1, 100);
  Check((PX = 56) and (PY = 56), 'down the bar, and wait at the junction');
  PX := 72; PY := 8; DirX := 1; DirY := 0;
  L.LaneMove(PX, PY, DirX, DirY, 1, 0, 100);
  Check((PX < 104) and (PY = 56), 'round the bends without being told');
  { a turn asked for a little late is still taken }
  PX := 59; PY := 8; DirX := 1; DirY := 0;
  L.LaneMove(PX, PY, DirX, DirY, 0, 1, 8);
  Check((PX = 56) and (PY = 16), 'late turn');

  { finding the way: along the paths only }
  C := 2; R := 2; I := 0;
  while L.StepToward(C, R, 26, 14, NC, NR) and (I < 200) do
  begin
    Check(L.Open(NC, NR) and (Abs(NC - C) + Abs(NR - R) = 1), 'a single open step');
    C := NC; R := NR;
    Inc(I);
  end;
  Check((C = 26) and (R = 14) and (I = 36), 'there by a shortest way: ' + IntToStr(I));
  Check((Length(L.Route(2, 2, 26, 14)) = 36) and (L.Route(2, 2, 26, 14)[35].X = 26), 'the whole route');
  L.Free;

  { the brush trails; paint dries from the moment it is laid }
  L := Ring;
  Walk(8, 40);
  Check(L.SquarePainted(1, 0) and not L.SquarePainted(3, 0), 'the brush trails the painter');
  Check(L.Stage(12, 4) = 0, 'fresh');
  Check(L.Paw(24, 8) and not L.SquarePainted(1, 0), 'a paw print spoils it');
  Walk(8, 40);
  Check(L.SquarePainted(1, 0), 'and can be painted over');
  L.Dry(8);
  Check(L.Stage(12, 4) = 1, 'drying while still painting');
  L.Dry(13);
  Check(L.SquareDry(1, 0) and (L.Stage(12, 4) = 3) and not L.Spoil(12, 4, ptPaws), 'dry, and safe');
  Check(not L.Done, 'but not all painted');
  L.Free;

  { guarding lasts until the newest paint is dry; a touch-up is quicker }
  L := Ring;
  Walk(8, 40);
  L.Dry(15);
  Walk(40, 104);
  Check(L.Pace < 1, 'lazy while painting');
  L.StartGuard;
  Check(L.Guarding and (L.Pace = 1) and (Abs(L.WetFor - 20) < 0.1), 'guarding');
  L.Dry(6);
  Check(L.SquareDry(1, 0) and not L.SquareDry(5, 0), 'the old paint is dry first');
  Check(L.Paw(88, 8), 'the new can still be spoiled');
  Walk(72, 104);
  L.Dry(6.1);
  Check(L.IsDry(88 div Patch, 6 div Patch) and not L.SquareDry(5, 0),
    'touched up paint dries in its own time, the older paint around it in its own');
  L.Dry(8);
  Check(L.SquareDry(5, 0) and L.SquareDry(4, 0), 'all dry in the end');
  L.Left[88 div Patch, 8 div Patch] := 3;
  Check(L.SquareDry(5, 0) and (Abs(L.WetFor - 3) < 0.1) and not L.Done, 'one wet spot and it is not over');
  L.Free;

  { a wet paint sign stops animals, and can be taken back }
  L := Ring;
  C := 2; R := 2;
  Check(L.StepToward(C, R, 26, 2, NC, NR), 'a way along the top');
  L.PlaceSign(8, 2);
  Check(not L.Open(8, 2) and not L.Open(10, 2) and L.Open(11, 2), 'the sign closes the path there');
  I := 0;
  while L.StepToward(C, R, 26, 2, NC, NR) and (I < 200) do begin C := NC; R := NR; Inc(I); end;
  Check((C = 26) and (I > 24), 'round the other way: ' + IntToStr(I));
  L.PlaceSign(2, 8);
  Check(not L.StepToward(2, 2, 26, 2, NC, NR), 'two signs can shut it in');
  Check(not L.TakeSign(100, 100) and L.TakeSign(32, 8) and L.Open(8, 2) and (Length(L.Signs) = 1), 'taken back');
  L.Free;

  { an exit: cats can get out to the grass through it, the painter cannot, and a sign shuts it }
  L := TLevel.Parse(Map(['', '', '', '..c....x', '.....@pppppp', '.....p.....p', '.....ppppppp']));
  Check((Length(L.Gates) = 1) and (L.CourseL = 5) and (L.CourseT = 4), 'the course and its exit');
  Check(L.InYard(10, 14) and L.Open(10, 14) and not L.OnCourse(10, 14), 'the grass is for animals');
  Check(L.InYard(26, 14) and not L.Open(26, 16), 'the wall keeps them out elsewhere');
  Check(L.StepToward(10, 14, 26, 18, NC, NR), 'in through the exit');
  Check(Length(L.Route(30, 6, 30, 18)) >= 12, 'and the way goes by it');
  L.SetSign(7 * Cell + 8, 4 * Cell + 8);
  Check((Length(L.Signs) = 1) and (L.Signs[0].Y = (3 * Cell + 8) div Grain) and L.Open(30, 18),
    'at the mouth the sign goes across the exit, not the path');
  Check(not L.StepToward(10, 14, 26, 18, NC, NR), 'and shuts it');
  Check(L.AnyReachable(10, 14, C, R) and L.InYard(C, R), 'still free to roam the grass');
  Check(L.TakeSign(7 * Cell + 8, 4 * Cell + 8) and L.StepToward(10, 14, 26, 18, NC, NR), 'taken back from the mouth');

  Check(L.ExitAt(7, 4, DirX, DirY) and (DirX = 0) and (DirY = -1) and not L.ExitAt(8, 4, DirX, DirY), 'where the way out is');

  { the painter goes out by the exit, wanders, and comes back }
  PX := 7 * Cell + 8; PY := 4 * Cell + 8; DirX := 1; DirY := 0; Outside := False;
  L.Walk(PX, PY, DirX, DirY, Outside, 0, -1, 16);
  Check((PX = 120) and (PY = 3 * Cell + 8) and not Outside, 'up into the exit');
  L.Walk(PX, PY, DirX, DirY, Outside, 0, -1, 20);
  Check(Outside and (PY < 40), 'and on out');
  L.Walk(PX, PY, DirX, DirY, Outside, -1, 0, 40);
  Check(Outside and (PX = 80), 'free on the grass');
  L.Walk(PX, PY, DirX, DirY, Outside, 0, 1, 100);
  Check((PY + BodyHalf <= L.CourseT * Cell - WallWide + 0.01) and Outside, 'the wall stops him elsewhere');
  L.Walk(PX, PY, DirX, DirY, Outside, 1, 0, 36);
  L.Walk(PX, PY, DirX, DirY, Outside, 0, -1, 2);
  L.Walk(PX, PY, DirX, DirY, Outside, 1, 0, 2);
  L.Walk(PX, PY, DirX, DirY, Outside, 0, 1, 16);
  Check(not Outside and (PY = 4 * Cell + 8), 'back in by the exit: ' + Format('%.0f,%.0f', [PX, PY]));
  L.Free;

  { milk and bones: each smelt by its own, within reach, finished, then gone }
  L := Ring;
  Check(L.NearestBait('m', 8, 8) < 0, 'no milk yet');
  L.PutBait('m', 56, 8, 200, 100);
  Check((L.NearestBait('m', 8, 8) = 0) and (L.NearestBait('m', 8 + L.Sniff + 60, 8) < 0), 'smelt near, not far');
  Check(L.NearestBait('o', 8, 8) < 0, 'milk is nothing to a dog');
  Check(not L.TakeEmpty(0, Bait, PX, PY), 'not empty yet');
  L.Consume(0, L.MilkTime + 0.1);
  Check((L.NearestBait('m', 8, 8) < 0) and L.TakeEmpty(0, Bait, PX, PY) and (Bait = 'm') and (PX = 200) and
    (Length(L.Baits) = 0), 'finished, and goes back where it came from');
  L.PutBait('o', 56, 8, 200, 100);
  Check(L.TakeBait(60, 8, Bait, PX, PY) and (Bait = 'o') and (PY = 100), 'or is picked up again');
  L.Free;

  { a sign can be found and taken away from outside: the goat does; and marks can be broad }
  L := Ring;
  L.PlaceSign(14, 2);
  Check((L.NearestSign(56, 8, 100) = 0) and (L.NearestSign(200, 8, 20) < 0), 'a sign is found by its reach');
  L.DropSign(0);
  Check((Length(L.Signs) = 0) and L.Open(14, 2), 'and once gone the way is open');
  L.Free;

  { a cardboard sign falls apart; a proper one does not }
  L := Ring;
  L.PlaceSign(14, 2);
  Check((L.AgeSigns(1000) = 0) and (Length(L.Signs) = 1), 'a proper sign lasts');
  L.DropSign(0);
  L.SignLife := 5;
  L.PlaceSign(14, 2);
  Check((L.AgeSigns(4) = 0) and (L.AgeSigns(1.5) = 1) and (Length(L.Signs) = 0) and L.Open(14, 2),
    'cardboard gives out and the way opens');
  L.Free;

  { tools may start out on the grass, and are no part of the paths there }
  L := TLevel.Parse(Map(['', '', '.m', '.......x', '.....@pppppp.n', '.....p.....p', '.....ppppppp']));
  Check((L.CourseL = 5) and (L.CourseR = 11) and (L.Parts > 0) and (Length(L.Spawns) = 2), 'tools outside');
  L.Free;

  Lines := TStringList.Create;
  N := 1;
  while FileExists(Format('assets/level%d.txt', [N])) do
  begin
    Lines.LoadFromFile(Format('assets/level%d.txt', [N]));
    L := TLevel.Parse(Lines.Text);
    Took := Bot(L);
    Check(L.PartsPainted = L.Parts, Format('level %d: everything can be painted (%d of %d)',
      [N, L.PartsPainted, L.Parts]));
    WriteLn(Format('level %d: the bot paints it in %.1f of %.0f s; then up to %.0f s of guarding',
      [N, Took, L.TimeLimit, L.DryTime]));
    Check(Took < L.TimeLimit * 0.8, Format('level %d: enough time, with a margin for the animals', [N]));
    Check(Took < Round(L.TimeLimit * 0.85) * 0.95, Format('level %d: still enough on hard', [N]));
    L.StartGuard;
    L.Dry(L.WetFor + 0.01);
    Check(L.Done, Format('level %d: left alone, it all dries', [N]));
    L.Free;
    Inc(N);
  end;
  Check(N > 1, 'there is a level');
  Lines.Free;

  if Failed = 0 then WriteLn('all tests passed') else Halt(1);
end.
