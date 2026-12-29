{ The adversaries.  Each is one class: its letter in the level files, its art, and how it behaves.
  To add one, derive from TPest and list the class in Kinds at the bottom. }
unit upests;

{$mode objfpc}{$H+}

interface

uses
  Math, Types, mgGfx, mgSprite, ulevel;

type
  TTool = (tlNone, tlNoisemaker, tlMilk);

  TPest = class(TSprite)
  public
    Level: TLevel;
    Flock: TSpriteList;           { everyone on the field, for those who mind each other }
    PainterX, PainterY: Single;   { where the painter is, told before each Think }
    constructor Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer); virtual;
    class function Letter: Char; virtual; abstract;
    class function Art: string; virtual; abstract;
    class function FrameSize: Integer; virtual;    { of its pictures, pixels a side }
    { one step of its life; True when it has just spoiled a square }
    function Think(Dt: Single): Boolean; virtual; abstract;
    { the painter has walked into it; (DX, DY) points away from the painter }
    procedure Shove(DX, DY: Single); virtual;
    { a tool has been used at (FromX, FromY) }
    procedure Scare(Tool: TTool; FromX, FromY: Single); virtual;
  end;
  TPestClass = class of TPest;

  { The grey cat.  Heads for the painter, now and then for wet paint, and leaves paw prints.
    Can be pushed. }
  TCat = class(TPest)
  private
    FTargetX, FTargetY, FAtX, FAtY: Integer;   { points of the level's walking grain }
    FMoving, FShoved: Boolean;
    FAfterPaint: Boolean;            { else after the painter }
    FGoalX, FGoalY: Integer;
    FInterest: Single;               { time until it thinks of something else }
    FLook: Single;                   { eyeing where it means to go }
    FStamina: Single;                { walking left in it before it sits }
    FStill: Boolean;                 { has been stopped: its paws mark the spot as it goes }
    FLured: Boolean;                 { has smelt milk, and can think of nothing else }
    FRoute: TWay;          { the way it showed }
    FTrap: Single;                   { startled by a sign it was pushed into }
    FRest, FStepX, FStepY: Single;   { FStep: where the last paw print was }
    FPushX, FPushY, FPushed: Integer;   { being sent back to a junction }
    procedure NewIdea;
    function PushOn: Boolean;
    function Lured(Dt: Single): Boolean;     { true while it is at the saucer }
    procedure Trap;
    function Apart(PX, PY: Single): Single;   { from the nearest other cat or where it is bound }
  protected
    function PaintTaste: Single; virtual;     { how often wet paint wins over the painter }
    function Timid: Boolean; virtual;         { backs off from another cat }
  private
    procedure Choose;
  public
    constructor Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer); override;
    class function Letter: Char; override;
    class function Art: string; override;
    class function FrameSize: Integer; override;
    function Think(Dt: Single): Boolean; override;
    procedure Shove(DX, DY: Single); override;
    { sizing up its next move: true while it does, with the pixel it has in mind }
    function Trapped: Boolean;
  end;

  { The ginger cat.  Loves wet paint, well away from the grey one, which it does not care for. }
  TGingerCat = class(TCat)
  protected
    function PaintTaste: Single; override;
    function Timid: Boolean; override;
  public
    class function Letter: Char; override;
    class function Art: string; override;
  end;

  { Flies over everything and drops messes on wet paint.  Only noise moves it. }
  TBird = class(TPest)
  private
    FGoX, FGoY, FWait, FAway: Single;
    procedure Choose;
  public
    constructor Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer); override;
    class function Letter: Char; override;
    class function Art: string; override;
    function Think(Dt: Single): Boolean; override;
    procedure Scare(Tool: TTool; FromX, FromY: Single); override;
  end;

const
  NoiseRange = 140;   { how far the noisemaker carries, pixels }

function PestClass(Letter: Char): TPestClass;   { nil when the letter is not a pest }

implementation

const
  StandTime = 0.35;   { from sitting to pointing }

function Centre(N: Integer): Single;
begin
  Result := N * Cell + Cell / 2;
end;

constructor TPest.Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer);
begin
  inherited Create(AImage, Centre(C), Centre(R));
  Level := ALevel;
  HalfW := 9;
  HalfH := 9;
  FrameCount := 1;   { pests choose their own frames }
end;

class function TPest.FrameSize: Integer;
begin
  Result := 32;
end;

class function TCat.FrameSize: Integer;
begin
  Result := 20;
end;

procedure TPest.Shove(DX, DY: Single);
begin
end;

procedure TPest.Scare(Tool: TTool; FromX, FromY: Single);
begin
end;

constructor TCat.Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer);
begin
  inherited;
  HalfW := 6; HalfH := 6;
  FAtX := Round(X / Grain); FAtY := Round(Y / Grain);
  FStepX := X; FStepY := Y;
  FRest := 2;   { a moment's peace at the start }
  Frame := 2;
  FStamina := Level.CatWalk;
end;

class function TCat.Letter: Char;
begin
  Result := 'g';
end;

class function TCat.Art: string;
begin
  Result := 'cat-grey';
end;

function TCat.PaintTaste: Single;
begin
  Result := 0.2;
end;

function TCat.Timid: Boolean;
begin
  Result := False;
end;

function TGingerCat.PaintTaste: Single;
begin
  Result := 0.85;
end;

function TGingerCat.Timid: Boolean;
begin
  Result := True;
end;

class function TGingerCat.Letter: Char;
begin
  Result := 'c';
end;

class function TGingerCat.Art: string;
begin
  Result := 'cat';
end;

function TCat.Apart(PX, PY: Single): Single;
var
  I: Integer;
  Other: TCat;
begin
  Result := Width;
  if Flock = nil then Exit;
  for I := 0 to Flock.Count - 1 do
    if (Flock[I] is TCat) and (Flock[I] <> Self) then
    begin
      Other := TCat(Flock[I]);
      Result := Min(Result, Hypot(Other.X - PX, Other.Y - PY));
      Result := Min(Result, Hypot(Other.FGoalX * Grain - PX, Other.FGoalY * Grain - PY));
    end;
end;

{ the painter, or a spot of wet paint if there is any: of a few, the one furthest from other cats }
procedure TCat.NewIdea;
var
  PX, PY, N, I, J: Integer;
  Wet: array of TPoint;
  Best, D: Single;
  Pick: TPoint;
begin
  FInterest := 3 + Random * 4;
  FLook := Level.CatLook;
  { out through a gate for a stroll on the grass }
  if (Length(Level.Gates) > 0) and (Random(100) < Level.Roam) then
    for I := 1 to 200 do
    begin
      PX := Random(NodesX); PY := Random(NodesY);
      if Level.InYard(PX, PY) and Level.Open(PX, PY) and
        (PX * Grain >= (Level.CourseL - 5) * Cell) and (PX * Grain <= (Level.CourseR + 6) * Cell) and
        (PY * Grain >= (Level.CourseT - 4) * Cell) and (PY * Grain <= (Level.CourseB + 5) * Cell) then
      begin
        FGoalX := PX; FGoalY := PY;
        FAfterPaint := True;   { a fixed spot, not the painter }
        FInterest := 60;       { it will get there, sitting down or no }
        Exit;
      end;
    end;
  FAfterPaint := Random < PaintTaste;
  if not FAfterPaint then Exit;
  SetLength(Wet, PCols * PRows);
  N := 0;
  for PX := 0 to PCols - 1 do
    for PY := 0 to PRows - 1 do
      if Level.IsWet(PX, PY) then
      begin
        Wet[N] := Point(PX * Patch, PY * Patch);
        Inc(N);
      end;
  FAfterPaint := N > 0;
  if not FAfterPaint then Exit;
  Best := -1;
  Pick := Wet[0];
  for I := 1 to 8 do
  begin
    J := Random(N);
    D := Apart(Wet[J].X, Wet[J].Y);
    if D > Best then
    begin
      Best := D;
      Pick := Wet[J];
    end;
  end;
  FAfterPaint := Level.NearestOpen(Pick.X, Pick.Y, FGoalX, FGoalY);
end;

{ the next point on the way to whatever it is after }
procedure TCat.Choose;
var
  Tries, NX, NY: Integer;
  Fresh: Boolean;
begin
  for Tries := 1 to 2 do
  begin
    Fresh := FInterest <= 0;
    if Fresh then NewIdea;
    if not FAfterPaint then Level.NearestOpen(PainterX, PainterY, FGoalX, FGoalY);
    if Level.StepToward(FAtX, FAtY, FGoalX, FGoalY, NX, NY) then
    begin
      if Fresh and Level.InYard(FAtX, FAtY) then
      begin
        FInterest := 60;   { new ideas when it gets there }
        { heading for the course it says so, which gives away the exit; a stroll it does not }
        if Level.InYard(FGoalX, FGoalY) then FLook := 0;
      end;
      if Fresh and (FLook > 0) then
      begin
        FRoute := Level.Route(FAtX, FAtY, FGoalX, FGoalY);
        Exit;   { it looks before it goes }
      end;
      FTargetX := NX;
      FTargetY := NY;
      FMoving := True;
      Exit;
    end;
    FInterest := 0;   { got there, or cannot: think again }
  end;
  { shut off by signs from what it wants: somewhere it can get to will do }
  FLook := 0;
  if Level.AnyReachable(FAtX, FAtY, FGoalX, FGoalY) then
  begin
    FAfterPaint := True;
    FInterest := 4;
  end
  else
    FRest := 1;   { nowhere to go: sit }
end;

procedure TCat.Trap;
begin
  FTrap := Level.TrapTime;
  FMoving := False;
  FShoved := False;
  FLook := 0;
  FRest := 0;
  FInterest := 0;
end;

function TCat.Trapped: Boolean;
begin
  Result := FTrap > 0;
end;

{ a saucer within sniffing distance that it can get to beats any other idea }
function TCat.Lured(Dt: Single): Boolean;
var
  I, GX, GY: Integer;
begin
  Result := False;
  I := Level.NearestSaucer(X, Y);
  if (I >= 0) and Level.NearestOpen(Level.Saucers[I].X, Level.Saucers[I].Y, GX, GY) then
  begin
    if Hypot(Level.Saucers[I].X - X, Level.Saucers[I].Y - Y) <= 9 then
    begin
      Level.Sip(I, Dt);
      FLured := True;
      FMoving := False;
      FStill := True;
      FLook := 0;
      FRest := 0;
      Frame := 2;
      Exit(True);
    end;
    if not FLured and (Length(Level.Route(FAtX, FAtY, GX, GY)) > 0) then
    begin
      FLured := True;
      FRest := 0;
      FMoving := False;
      FLook := 1;   { a sniff, and off }
    end;
    if FLured then
    begin
      FGoalX := GX; FGoalY := GY;
      FAfterPaint := True;
      FInterest := 1;
    end;
  end
  else if FLured then
  begin
    FLured := False;
    FInterest := 0;
  end;
end;

function TCat.Think(Dt: Single): Boolean;
var
  DX, DY, Dist, Step, Face: Single;
  I: Integer;
begin
  Result := False;
  FInterest := FInterest - Dt;
  if FTrap > 0 then
  begin
    FStill := True;
    Frame := 2;
    FTrap := FTrap - Dt;
    Exit;
  end;
  if not FShoved and Lured(Dt) then Exit;
  { no love lost: the timid one makes off }
  if Timid and not FShoved and (Flock <> nil) then
    for I := 0 to Flock.Count - 1 do
      if (Flock[I] is TCat) and (Flock[I] <> Self) and
        (Hypot(TCat(Flock[I]).X - X, TCat(Flock[I]).Y - Y) < 18) then
        Shove(X - TCat(Flock[I]).X + 0.01, Y - TCat(Flock[I]).Y);
  if FRest > 0 then
  begin
    FStill := True;
    Frame := 2;
    FRest := FRest - Dt;
    Exit;
  end;
  if not FMoving and (FLook > 0) then
  begin
    FStill := True;
    { up on its feet for a moment, then pointing the way until it is off }
    if FLook > Level.CatLook - StandTime then Frame := 0 else Frame := 3;
    FLook := FLook - Dt;
    { it faces the first way it will have to go sideways, else towards the target }
    Face := FGoalX * Grain - X;
    for I := 0 to High(FRoute) do
      if Abs(FRoute[I].X * Grain - X) >= Grain then
      begin
        Face := FRoute[I].X * Grain - X;
        Break;
      end;
    if Face <> 0 then FlipX := Face < 0;
    Exit;
  end;
  if not FMoving then Choose;
  if not FMoving then Exit;
  { up it gets: if the brush went round it while it sat, this is where it shows }
  if FStill then
  begin
    FStill := False;
    FStepX := X; FStepY := Y;
    Result := Level.Paw(X, Y + 4);
  end;

  DX := FTargetX * Grain - X;
  DY := FTargetY * Grain - Y;
  Dist := Hypot(DX, DY);
  if FShoved then Step := 200 * Dt else Step := Level.CatSpeed * Level.Pace * Dt;
  if Dist <= Step then
  begin
    X := FTargetX * Grain;
    Y := FTargetY * Grain;
    FMoving := False;
    FAtX := FTargetX; FAtY := FTargetY;
    if FShoved and PushOn then Exit;
    if FTrap > 0 then Exit;
    { a shove leaves it put out for a moment; and after a bit of walking it sits down, then has
      a new idea }
    { pushed out on the grass it sulks there a good while }
    if FShoved and Level.InYard(FAtX, FAtY) then FRest := 2 * Level.CatPause
    else if FShoved then FRest := 1.5
    else if (FStamina <= 0) and not FLured and not Level.InYard(FAtX, FAtY) then
    begin
      FRest := Level.CatPause * (0.5 + Random);
      FStamina := Level.CatWalk * (0.5 + Random);
      { a new idea when it gets up, unless it is on its way out }
      if not Level.InYard(FGoalX, FGoalY) then FInterest := 0;
    end;
    FShoved := False;
  end
  else
  begin
    X := X + DX / Dist * Step;
    Y := Y + DY / Dist * Step;
    if Abs(DX) > 1 then FlipX := DX < 0;
  end;
  Age := Age + Dt;
  Frame := Trunc(Age * 6) and 1;
  if not FShoved and not Level.InYard(FAtX, FAtY) then FStamina := FStamina - Dt;

  FAtX := Round(X / Grain);
  FAtY := Round(Y / Grain);
  if Hypot(X - FStepX, Y - FStepY) >= 16 then
  begin
    FStepX := X; FStepY := Y;
    Result := Level.Paw(X, Y + 4) or Result;
  end;
end;

{ a pushed cat keeps going, round any bend, until it reaches a junction }
function TCat.PushOn: Boolean;
var
  EX, EY: Integer;

  function Go(AX, AY: Integer): Boolean;
  begin
    if Level.Signed(FAtX + AX, FAtY + AY) then
    begin
      Trap;
      Exit(True);   { the push ends here }
    end;
    Result := Level.Open(FAtX + AX, FAtY + AY);
    if not Result then Exit;
    FPushX := AX; FPushY := AY;
    FTargetX := FAtX + AX;
    FTargetY := FAtY + AY;
    FMoving := True;
    Inc(FPushed);
  end;

begin
  Result := False;
  { passing an exit, it bolts out of it }
  if ((FAtX * Grain) mod Cell = Cell div 2) and ((FAtY * Grain) mod Cell = Cell div 2) and
    Level.ExitAt(FAtX * Grain div Cell, FAtY * Grain div Cell, EX, EY) and
    ((EX <> -FPushX) or (EY <> -FPushY)) and ((EX <> FPushX) or (EY <> FPushY)) then
  begin
    FPushed := 1;
    if Go(EX, EY) then Exit(True);
  end;
  { on the course it runs to a junction; on the grass, a couple of squares }
  if Level.InYard(FAtX, FAtY) then
  begin
    if FPushed > 8 then Exit;
  end
  else if ((FAtX * Grain) mod Cell = Cell div 2) and ((FAtY * Grain) mod Cell = Cell div 2) and
    (FPushed > 1) and (Level.Ways(FAtX * Grain div Cell, FAtY * Grain div Cell) > 0) and
    Level.Junction(FAtX * Grain div Cell, FAtY * Grain div Cell) and
    { a junction with an exit straight ahead does not stop it }
    not Level.Open(FAtX + 3 * FPushX, FAtY + 3 * FPushY) then Exit;
  if FPushed > 60 then Exit;
  Result := Go(FPushX, FPushY) or Go(FPushY, FPushX) or Go(-FPushY, -FPushX);
end;

{ sent off along the path, away from the painter; PushOn carries it to the junction }
procedure TCat.Shove(DX, DY: Single);

  function Try_(StepX, StepY: Integer): Boolean;
  begin
    if ((StepX <> 0) or (StepY <> 0)) and Level.Signed(FAtX + StepX, FAtY + StepY) then
    begin
      Trap;
      Exit(True);
    end;
    Result := ((StepX <> 0) or (StepY <> 0)) and Level.Open(FAtX + StepX, FAtY + StepY);
    if not Result then Exit;
    FPushX := StepX; FPushY := StepY; FPushed := 1;
    FTargetX := FAtX + StepX;
    FTargetY := FAtY + StepY;
    FMoving := True;
    FShoved := True;
    FRest := 0;
    FLook := 0;
    FInterest := 0;
  end;

begin
  if FShoved or (FTrap > 0) then Exit;
  FLured := False;   { a trapped cat will not budge }
  if Abs(DX) >= Abs(DY) then
  begin
    if not Try_(Sign(DX), 0) then Try_(0, Sign(DY));
  end
  else if not Try_(0, Sign(DY)) then Try_(Sign(DX), 0);
end;

constructor TBird.Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer);
begin
  inherited;
  Layer := 1;       { over everything on the ground }
  FWait := 6;
  Choose;
end;

class function TBird.Letter: Char;
begin
  Result := 'b';
end;

class function TBird.Art: string;
begin
  Result := 'bird';
end;

{ usually makes for some wet paint, if there is any }
procedure TBird.Choose;
var
  C, R, N: Integer;
begin
  C := Random(Cols);
  R := Random(Rows);
  if Random < 0.6 then
    for N := 1 to 60 do
    begin
      C := Random(Cols);
      R := Random(Rows);
      if Level.WetSquare(C, R) then Break;
    end;
  FGoX := Centre(C);
  FGoY := Centre(R);
end;

function TBird.Think(Dt: Single): Boolean;
var
  DX, DY, Dist, Step: Single;
begin
  Result := False;
  Age := Age + Dt;
  Frame := Trunc(Age * 7) and 1;
  if FWait > 0 then FWait := FWait - Dt;
  if FAway > 0 then
  begin
    FAway := FAway - Dt;
    if FAway <= 0 then Choose;
  end;
  DX := FGoX - X;
  DY := FGoY - Y;
  Dist := Hypot(DX, DY);
  if FAway > 0 then Step := 220 * Dt else Step := Level.BirdSpeed * Level.Pace * Dt;
  if Dist > Step then
  begin
    X := X + DX / Dist * Step;
    Y := Y + DY / Dist * Step;
    if Abs(DX) > 1 then FlipX := DX < 0;
  end
  else if FAway <= 0 then
  begin
    if FWait <= 0 then
    begin
      Result := Level.Mess(X, Y);
      if Result then FWait := 5 / Max(Level.Pace, 0.1);
    end;
    Choose;
  end;
end;

procedure TBird.Scare(Tool: TTool; FromX, FromY: Single);
var
  Dist: Single;
begin
  Dist := Hypot(X - FromX, Y - FromY);
  if (Tool <> tlNoisemaker) or (Dist > NoiseRange) then Exit;
  Dist := Max(Dist, 1);
  { off the field, straight away from the noise }
  FGoX := X + (X - FromX) / Dist * 800;
  FGoY := Y + (Y - FromY) / Dist * 800;
  FAway := 8;
end;

const
  Kinds: array[0..2] of TPestClass = (TCat, TGingerCat, TBird);

function PestClass(Letter: Char): TPestClass;
var
  I: Integer;
begin
  for I := 0 to High(Kinds) do
    if Kinds[I].Letter = Letter then Exit(Kinds[I]);
  Result := nil;
end;

end.
