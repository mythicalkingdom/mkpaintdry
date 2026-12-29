{ The adversaries.  Each is one class: its letter in the level files, its art, and how it behaves.
  To add one, derive from TPest and list the class in Kinds at the bottom. }
unit upests;

{$mode objfpc}{$H+}

interface

uses
  Math, mgGfx, mgSprite, ulevel;

type
  TTool = (tlNone, tlNoisemaker);

  TPest = class(TSprite)
  public
    Level: TLevel;
    PainterX, PainterY: Single;   { where the painter is, told before each Think }
    constructor Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer); virtual;
    class function Letter: Char; virtual; abstract;
    class function Art: string; virtual; abstract;
    { one step of its life; True when it has just spoiled a square }
    function Think(Dt: Single): Boolean; virtual; abstract;
    { the painter has walked into it; (DX, DY) points away from the painter }
    procedure Shove(DX, DY: Single); virtual;
    { a tool has been used at (FromX, FromY) }
    procedure Scare(Tool: TTool; FromX, FromY: Single); virtual;
  end;
  TPestClass = class of TPest;

  { Heads for the painter or for wet paint, whichever takes its fancy, and leaves paw prints.
    Can be pushed. }
  TCat = class(TPest)
  private
    FTargetX, FTargetY, FAtX, FAtY: Integer;   { points of the level's walking grain }
    FMoving, FShoved: Boolean;
    FAfterPaint: Boolean;            { else after the painter }
    FGoalX, FGoalY: Integer;
    FInterest: Single;               { time until it thinks of something else }
    FRest, FStepX, FStepY: Single;   { FStep: where the last paw print was }
    FPushX, FPushY, FPushed: Integer;   { being sent back to a junction }
    procedure NewIdea;
    function PushOn: Boolean;
    procedure Choose;
  public
    constructor Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer); override;
    class function Letter: Char; override;
    class function Art: string; override;
    function Think(Dt: Single): Boolean; override;
    procedure Shove(DX, DY: Single); override;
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

procedure TPest.Shove(DX, DY: Single);
begin
end;

procedure TPest.Scare(Tool: TTool; FromX, FromY: Single);
begin
end;

constructor TCat.Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer);
begin
  inherited;
  FAtX := Round(X / Grain); FAtY := Round(Y / Grain);
  FStepX := X; FStepY := Y;
  FRest := 2;   { a moment's peace at the start }
end;

class function TCat.Letter: Char;
begin
  Result := 'c';
end;

class function TCat.Art: string;
begin
  Result := 'cat';
end;

{ the painter, or some spot of wet paint if there is any }
procedure TCat.NewIdea;
var
  PX, PY, Found, WetX, WetY: Integer;
begin
  FInterest := 3 + Random * 4;
  FAfterPaint := Random < 0.5;
  if not FAfterPaint then Exit;
  Found := 0;
  WetX := 0; WetY := 0;
  for PX := 0 to PCols - 1 do
    for PY := 0 to PRows - 1 do
      if Level.IsWet(PX, PY) then
      begin
        { each wet patch as likely as any other }
        Inc(Found);
        if Random(Found) = 0 then
        begin
          WetX := PX;
          WetY := PY;
        end;
      end;
  FAfterPaint := (Found > 0) and Level.NearestOpen(WetX * Patch, WetY * Patch, FGoalX, FGoalY);
end;

{ the next point on the way to whatever it is after }
procedure TCat.Choose;
var
  Tries, NX, NY: Integer;
begin
  for Tries := 1 to 2 do
  begin
    if FInterest <= 0 then NewIdea;
    if not FAfterPaint then Level.NearestOpen(PainterX, PainterY, FGoalX, FGoalY);
    if Level.StepToward(FAtX, FAtY, FGoalX, FGoalY, NX, NY) then
    begin
      FTargetX := NX;
      FTargetY := NY;
      FMoving := True;
      Exit;
    end;
    FInterest := 0;   { got there, or cannot: think again }
  end;
end;

function TCat.Think(Dt: Single): Boolean;
var
  DX, DY, Dist, Step: Single;
begin
  Result := False;
  FInterest := FInterest - Dt;
  if FRest > 0 then
  begin
    FRest := FRest - Dt;
    Exit;
  end;
  if not FMoving then Choose;
  if not FMoving then Exit;

  DX := FTargetX * Grain - X;
  DY := FTargetY * Grain - Y;
  Dist := Hypot(DX, DY);
  if FShoved then Step := 200 * Dt else Step := Level.CatSpeed * Dt;
  if Dist <= Step then
  begin
    X := FTargetX * Grain;
    Y := FTargetY * Grain;
    FMoving := False;
    FAtX := FTargetX; FAtY := FTargetY;
    if FShoved and PushOn then Exit;
    if FShoved then FRest := 1.5 else if Random < 0.01 then FRest := Random * 1.2;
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

  FAtX := Round(X / Grain);
  FAtY := Round(Y / Grain);
  if Hypot(X - FStepX, Y - FStepY) >= 16 then
  begin
    FStepX := X; FStepY := Y;
    Result := Level.Paw(X, Y + 4);
  end;
end;

{ a pushed cat keeps going, round any bend, until it reaches a junction }
function TCat.PushOn: Boolean;

  function Go(AX, AY: Integer): Boolean;
  begin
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
  if ((FAtX * Grain) mod Cell = Cell div 2) and ((FAtY * Grain) mod Cell = Cell div 2) and
    (FPushed > 1) and Level.Junction(FAtX * Grain div Cell, FAtY * Grain div Cell) then Exit;
  if FPushed > 60 then Exit;
  Result := Go(FPushX, FPushY) or Go(FPushY, FPushX) or Go(-FPushY, -FPushX);
end;

{ sent off along the path, away from the painter; PushOn carries it to the junction }
procedure TCat.Shove(DX, DY: Single);

  function Try_(StepX, StepY: Integer): Boolean;
  begin
    Result := ((StepX <> 0) or (StepY <> 0)) and Level.Open(FAtX + StepX, FAtY + StepY);
    if not Result then Exit;
    FPushX := StepX; FPushY := StepY; FPushed := 1;
    FTargetX := FAtX + StepX;
    FTargetY := FAtY + StepY;
    FMoving := True;
    FShoved := True;
    FRest := 0;
  end;

begin
  if FShoved then Exit;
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
  if FAway > 0 then Step := 220 * Dt else Step := Level.BirdSpeed * Dt;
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
      if Result then FWait := 5;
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
  Kinds: array[0..1] of TPestClass = (TCat, TBird);

function PestClass(Letter: Char): TPestClass;
var
  I: Integer;
begin
  for I := 0 to High(Kinds) do
    if Kinds[I].Letter = Letter then Exit(Kinds[I]);
  Result := nil;
end;

end.
