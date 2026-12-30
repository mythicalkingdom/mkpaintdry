{ The adversaries.  Each is one class: its letter in the level files, its art, and how it behaves.
  To add one, derive from TPest and list the class in Kinds at the bottom. }
unit upests;

{$mode objfpc}{$H+}

interface

uses
  Math, Types, mgGfx, mgSprite, ulevel;

type
  TTool = (tlNone, tlNoisemaker, tlMilk, tlBone);

  { a moment an animal has something to say about }
  TMoment = (moRest, moRise, moPush);

  TPest = class(TSprite)
  public
    Level: TLevel;
    Flock: TSpriteList;           { everyone on the field, for those who mind each other }
    PainterX, PainterY: Single;   { where the painter is, told before each Think }
    Cry: string;                  { a call it has just made, for whoever plays the sounds }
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
    FBeside: Boolean;                { has flopped down by the painter and said so }
    FLured: Boolean;                 { has smelt milk, and can think of nothing else }
    FRoute: TWay;          { the way it showed }
    FTrap: Single;                   { startled by a sign it was pushed into }
    FRest, FStepX, FStepY: Single;   { FStep: where the last paw print was }
    FPushX, FPushY, FPushed: Integer;   { being sent back to a junction }
    procedure NewIdea;
    function PushOn: Boolean;
    function Lured(Dt: Single): Boolean;     { true while it is at the saucer }
    procedure Trap; virtual;
    function Apart(PX, PY: Single): Single;   { from the nearest other cat or where it is bound }
  protected
    function PaintTaste: Single; virtual;     { how often wet paint wins over the painter }
    function Timid: Boolean; virtual;         { backs off from another cat }
    function Fancy: Char; virtual;            { the bait it cannot resist }
    function Speed: Single; virtual;          { at its own business, pixels a second }
    function Stint: Single; virtual;          { seconds on its feet before it sits }
    function Rest: Single; virtual;           { seconds it then sits }
    function Look: Single; virtual;           { seconds it shows its hand before setting off }
    function Devoted: Boolean; virtual;       { flops down beside the painter on reaching him }
    function Roams: Boolean; virtual;         { takes strolls on the grass }
    function Wary: Boolean; virtual;          { keeps clear of a dog }
    function Stride: Single; virtual;         { pixels between its marks }
    function Busy(Dt: Single): Boolean; virtual;   { something better to do than walk }
    procedure Via(var GX, GY: Integer); virtual;   { what to walk to on the way to (GX, GY) }
    function Voice(Moment: TMoment): string; virtual;
    function Print: Boolean; virtual;         { leave a paw print here }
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

  { The dog.  Adores the painter and will not be shoved: only a bone, or a wet paint sign in
    its way, keeps it off.  Cats will not stay near it. }
  TDog = class(TCat)
  protected
    function Voice(Moment: TMoment): string; override;
    function PaintTaste: Single; override;
    function Fancy: Char; override;
    function Speed: Single; override;
    function Stint: Single; override;
    function Rest: Single; override;
    function Print: Boolean; override;
    function Look: Single; override;
    function Devoted: Boolean; override;
    function Roams: Boolean; override;
    function Wary: Boolean; override;
  public
    constructor Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer); override;
    class function Letter: Char; override;
    class function Art: string; override;
    class function FrameSize: Integer; override;
    procedure Shove(DX, DY: Single); override;
  end;

  { The goat.  Eats wet paint signs.  Can be pushed. }
  TGoat = class(TCat)
  private
    FChew: Single;
    FAfter: Boolean;   { has its eye on a sign }
  protected
    function Voice(Moment: TMoment): string; override;
    procedure Trap; override;
    function Busy(Dt: Single): Boolean; override;
    function Fancy: Char; override;
    function Speed: Single; override;
    function Print: Boolean; override;
  public
    class function Letter: Char; override;
    class function Art: string; override;
  end;

  { Mother duck.  Her ducklings follow exactly where she has been, so push her and all go. }
  TDuck = class(TCat)
  private
    FPath: array[0..127] of record X, Y: Single; end;   { where she has been, a pixel apart }
    FSteps: Integer;
  protected
    function Voice(Moment: TMoment): string; override;
    function PaintTaste: Single; override;
    function Fancy: Char; override;
    function Stint: Single; override;
    function Print: Boolean; override;
  public
    class function Letter: Char; override;
    class function Art: string; override;
    function Think(Dt: Single): Boolean; override;
    procedure Behind(Pixels: Integer; out AX, AY: Single);
  end;

  { one of hers: never in a level file by itself }
  TDuckling = class(TPest)
  private
    FStepX, FStepY: Single;
  public
    Mother: TDuck;
    Place: Integer;    { 1 is first in line }
    class function Letter: Char; override;
    class function Art: string; override;
    class function FrameSize: Integer; override;
    function Think(Dt: Single): Boolean; override;
  end;

  { The hedgehog.  Very slow, will not be shoved, and drags a wide smear.  Noise curls it up. }
  THedgehog = class(TCat)
  protected
    function Voice(Moment: TMoment): string; override;
    function PaintTaste: Single; override;
    function Fancy: Char; override;
    function Speed: Single; override;
    function Stint: Single; override;
    function Rest: Single; override;
    function Look: Single; override;
    function Stride: Single; override;
    function Wary: Boolean; override;
    function Print: Boolean; override;
  public
    class function Letter: Char; override;
    class function Art: string; override;
    procedure Shove(DX, DY: Single); override;
    procedure Scare(Tool: TTool; FromX, FromY: Single); override;
  end;

  { The garden gnome.  Never moves while you might see it: only as you walk away. }
  TGnome = class(TCat)
  private
    FSeenX, FSeenY: Single;   { where the painter was }
    FKnown: Boolean;
  protected
    function Voice(Moment: TMoment): string; override;
    function PaintTaste: Single; override;
    function Fancy: Char; override;
    function Speed: Single; override;
    function Stint: Single; override;
    function Rest: Single; override;
    function Look: Single; override;
    function Roams: Boolean; override;
    function Wary: Boolean; override;
    function Print: Boolean; override;
  public
    constructor Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer); override;
    class function Letter: Char; override;
    class function Art: string; override;
    function Think(Dt: Single): Boolean; override;
    procedure Shove(DX, DY: Single); override;
  end;

  { The mole.  Works up under wet paint: a mound stirs first, and a boot on it sends it back. }
  TMole = class(TPest)
  private
    FState: (moUnder, moStirring, moUp);
    FWait: Single;
  public
    constructor Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer); override;
    class function Letter: Char; override;
    class function Art: string; override;
    class function FrameSize: Integer; override;
    function Think(Dt: Single): Boolean; override;
    procedure Shove(DX, DY: Single); override;
  end;

  { The monkey.  Climbs the wall when what it wants is on the other side, and a push by the
    wall tips it over.  The painter must go round by an exit. }
  TMonkey = class(TCat)
  private
    FVault: Single;                  { seconds of a climb still to go }
    FFromX, FFromY: Single;
    FThrown: Boolean;                { pushed over, not climbing for itself }
    function Across(PX, PY: Integer; out AX, AY: Integer): Boolean;   { over the wall from a point }
    procedure Climb(AX, AY: Integer; Thrown: Boolean);
  protected
    procedure Via(var GX, GY: Integer); override;
    function PaintTaste: Single; override;
    function Roams: Boolean; override;
    function Rest: Single; override;
    function Voice(Moment: TMoment): string; override;
    function Fancy: Char; override;
    function Speed: Single; override;
    function Print: Boolean; override;
  public
    class function Letter: Char; override;
    class function Art: string; override;
    function Think(Dt: Single): Boolean; override;
    procedure Shove(DX, DY: Single); override;
  end;

  { Flies over everything and drops messes on wet paint.  Only noise moves it. }
  TBird = class(TPest)
  private
    FGoX, FGoY, FWait, FAway: Single;
    FShadow: Boolean;              { keeping over the painter, for now }
    FOffX, FOffY: Single;          { where by the painter's head it hangs }
    FPatience: Single;             { before it thinks again, mess or no mess }
    procedure Choose;
    procedure Fancy;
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
  FStamina := Stint;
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

function TCat.Fancy: Char;
begin
  Result := 'm';
end;

function TCat.Speed: Single;
begin
  Result := Level.CatSpeed;
end;

function TCat.Stint: Single;
begin
  Result := Level.CatWalk;
end;

function TCat.Rest: Single;
begin
  Result := Level.CatPause;
end;

function TCat.Look: Single;
begin
  Result := Level.CatLook;
end;

function TCat.Devoted: Boolean;
begin
  Result := False;
end;

function TDog.Look: Single;
begin
  Result := 1.2;
end;

function TDog.Devoted: Boolean;
begin
  Result := True;
end;

function TCat.Roams: Boolean;
begin
  Result := True;
end;

function TCat.Wary: Boolean;
begin
  Result := True;
end;

function TCat.Stride: Single;
begin
  Result := 16;
end;

function TCat.Busy(Dt: Single): Boolean;
begin
  Result := Lured(Dt);
end;

procedure TCat.Via(var GX, GY: Integer);
begin
end;

function TDog.Roams: Boolean;
begin
  Result := False;
end;

function TDog.Wary: Boolean;
begin
  Result := False;
end;

{ ---- goat }

class function TGoat.Letter: Char;
begin
  Result := 'a';
end;

class function TGoat.Art: string;
begin
  Result := 'goat';
end;

function TGoat.Fancy: Char;
begin
  Result := #0;
end;

function TGoat.Speed: Single;
begin
  Result := 1.3 * Level.CatSpeed;
end;

function TGoat.Print: Boolean;
begin
  Result := Level.Paw(X, Y + 5, 1.2);
end;

procedure TGoat.Trap;
begin
  { a sign is no trap to it: it stops, and tucks in }
  FMoving := False;
  FShoved := False;
  FInterest := 0;
end;

{ a sign anywhere is what it wants; beside one, it chews until the sign is gone }
function TGoat.Busy(Dt: Single): Boolean;
var
  I, GX, GY: Integer;
  SX, SY: Single;
begin
  Result := False;
  I := Level.NearestSign(X, Y, 1000);
  if I < 0 then
  begin
    if FAfter then FInterest := 0;
    FAfter := False;
    FChew := 0;
    Exit;
  end;
  SX := Level.Signs[I].X * Grain;
  SY := Level.Signs[I].Y * Grain;
  if Hypot(SX - X, SY - Y) <= 16 then
  begin
    FMoving := False;
    FStill := True;
    FLook := 0;
    FRest := 0;
    FlipX := SX < X;
    Frame := 2;
    FChew := FChew + Dt * Level.Pace;
    if FChew >= 3 then
    begin
      Level.DropSign(I);
      Cry := 'munch';
      FChew := 0;
    end;
    Exit(True);
  end;
  FChew := 0;
  if Level.NearestOpen(SX, SY, GX, GY) and (Length(Level.Route(FAtX, FAtY, GX, GY)) > 0) then
  begin
    if not FAfter then
    begin
      FAfter := True;
      FMoving := False;
      FRest := 0;
      FLook := 1.2;
    end;
    FGoalX := GX; FGoalY := GY;
    FAfterPaint := True;
    FInterest := 1;
  end;
end;

{ ---- ducks }

class function TDuck.Letter: Char;
begin
  Result := 'k';
end;

class function TDuck.Art: string;
begin
  Result := 'duck';
end;

function TDuck.PaintTaste: Single;
begin
  Result := 0.8;
end;

function TDuck.Fancy: Char;
begin
  Result := #0;
end;

function TDuck.Stint: Single;
begin
  Result := 3 * Level.CatWalk;
end;

function TDuck.Print: Boolean;
begin
  Result := Level.Paw(X, Y + 4, 0.9);
end;

function TDuck.Think(Dt: Single): Boolean;
var
  LX, LY, Len: Single;
begin
  Result := inherited Think(Dt);
  if FSteps = 0 then
  begin
    FPath[0].X := X; FPath[0].Y := Y;
    FSteps := 1;
  end;
  repeat
    LX := FPath[(FSteps - 1) mod 128].X;
    LY := FPath[(FSteps - 1) mod 128].Y;
    Len := Hypot(X - LX, Y - LY);
    if Len < 1 then Break;
    FPath[FSteps mod 128].X := LX + (X - LX) / Len;
    FPath[FSteps mod 128].Y := LY + (Y - LY) / Len;
    Inc(FSteps);
  until False;
end;

procedure TDuck.Behind(Pixels: Integer; out AX, AY: Single);
var
  I: Integer;
begin
  AX := X; AY := Y;
  if FSteps = 0 then Exit;
  I := Max(0, FSteps - 1 - Min(Pixels, 127));
  AX := FPath[I mod 128].X;
  AY := FPath[I mod 128].Y;
end;

class function TDuckling.Letter: Char;
begin
  Result := #0;
end;

class function TDuckling.Art: string;
begin
  Result := 'duckling';
end;

class function TDuckling.FrameSize: Integer;
begin
  Result := 12;
end;

function TDuckling.Think(Dt: Single): Boolean;
var
  AX, AY: Single;
begin
  Result := False;
  Mother.Behind(13 * Place, AX, AY);
  if Hypot(AX - X, AY - Y) > 0.05 then
  begin
    if Abs(AX - X) > 0.05 then FlipX := AX < X;
    Age := Age + Dt;
    Frame := Trunc(Age * 8) and 1;
  end
  else
    Frame := 0;
  X := AX; Y := AY;
  if Hypot(X - FStepX, Y - FStepY) >= 12 then
  begin
    FStepX := X; FStepY := Y;
    Result := Level.Paw(X, Y + 3, 0.6);
  end;
end;

{ ---- hedgehog }

class function THedgehog.Letter: Char;
begin
  Result := 'h';
end;

class function THedgehog.Art: string;
begin
  Result := 'hedgehog';
end;

function THedgehog.PaintTaste: Single;
begin
  Result := 0.9;
end;

function THedgehog.Fancy: Char;
begin
  Result := #0;
end;

function THedgehog.Speed: Single;
begin
  Result := 0.55 * Level.CatSpeed;
end;

function THedgehog.Stint: Single;
begin
  Result := 6 * Level.CatWalk;
end;

function THedgehog.Rest: Single;
begin
  Result := 0.5 * Level.CatPause;
end;

function THedgehog.Look: Single;
begin
  Result := 1.5;
end;

function THedgehog.Stride: Single;
begin
  Result := 4;
end;

function THedgehog.Wary: Boolean;
begin
  Result := False;
end;

function THedgehog.Print: Boolean;
begin
  Result := Level.Smear(X, Y + 3, 5, 4);
end;

procedure THedgehog.Shove(DX, DY: Single);
begin
  { prickles }
end;

procedure THedgehog.Scare(Tool: TTool; FromX, FromY: Single);
begin
  if (Tool <> tlNoisemaker) or (Hypot(X - FromX, Y - FromY) > NoiseRange) then Exit;
  { into a ball, where it is }
  FMoving := False;
  FLook := 0;
  FInterest := 0;
  FRest := 10;
  Cry := 'squeak';
end;

{ ---- gnome }

constructor TGnome.Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer);
begin
  inherited;
  FRest := 0;
end;

class function TGnome.Letter: Char;
begin
  Result := 'z';
end;

class function TGnome.Art: string;
begin
  Result := 'gnome';
end;

function TGnome.PaintTaste: Single;
begin
  Result := 1;
end;

function TGnome.Fancy: Char;
begin
  Result := #0;
end;

function TGnome.Speed: Single;
begin
  Result := 1.8 * Level.CatSpeed;
end;

function TGnome.Stint: Single;
begin
  Result := 1000;
end;

function TGnome.Rest: Single;
begin
  Result := 0;
end;

function TGnome.Look: Single;
begin
  Result := 0;
end;

function TGnome.Roams: Boolean;
begin
  Result := False;
end;

function TGnome.Wary: Boolean;
begin
  Result := False;
end;

function TGnome.Print: Boolean;
begin
  Result := Level.Paw(X, Y + 5, 0.9);
end;

function TGnome.Think(Dt: Single): Boolean;
var
  Away: Boolean;
begin
  { walking away: he moved, and it took him further from here }
  Away := FKnown and (Hypot(PainterX - FSeenX, PainterY - FSeenY) > 0.1) and
    ((PainterX - FSeenX) * (X - PainterX) + (PainterY - FSeenY) * (Y - PainterY) < 0);
  FSeenX := PainterX; FSeenY := PainterY;
  FKnown := True;
  if Away then Exit(inherited Think(Dt));
  Frame := 2;
  FStill := True;
  Result := False;
end;

procedure TGnome.Shove(DX, DY: Single);
begin
  { solid stone }
end;

{ ---- mole }

constructor TMole.Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer);
begin
  inherited;
  HalfW := 7; HalfH := 7;
  FWait := 6;
  FState := moUnder;
  X := -100;   { nowhere to be seen }
end;

class function TMole.Letter: Char;
begin
  Result := 'e';
end;

class function TMole.Art: string;
begin
  Result := 'mole';
end;

class function TMole.FrameSize: Integer;
begin
  Result := 20;
end;

function TMole.Think(Dt: Single): Boolean;
var
  PX, PY, N: Integer;
  Wet: array of TPoint;
begin
  Result := False;
  Age := Age + Dt;
  FWait := FWait - Dt * Level.Pace;
  if FState = moStirring then Frame := Trunc(Age * 8) and 1;
  if FWait > 0 then Exit;
  case FState of
    moUnder:
      begin
        SetLength(Wet, PCols * PRows);
        N := 0;
        for PX := 0 to PCols - 1 do
          for PY := 0 to PRows - 1 do
            if Level.IsWet(PX, PY) then
            begin
              Wet[N] := Point(PX * Patch, PY * Patch);
              Inc(N);
            end;
        if N = 0 then
        begin
          FWait := 1;
          Exit;
        end;
        N := Random(N);
        X := Wet[N].X; Y := Wet[N].Y;
        FState := moStirring;
        FWait := 1.5;
        Frame := 0;
        Cry := 'rumble';
      end;
    moStirring:
      begin
        FState := moUp;
        FWait := 1.2;
        Frame := 2;
        Result := Level.Smear(X, Y, 11, 9);
      end;
    moUp:
      begin
        FState := moUnder;
        FWait := 4 + 3 * Random;
        X := -100;
      end;
  end;
end;

procedure TMole.Shove(DX, DY: Single);
begin
  if FState = moUnder then Exit;
  Cry := 'squeak';
  FState := moUnder;
  FWait := 8;
  X := -100;
end;

{ ---- monkey }

const
  ClimbTime = 2.0;   { seconds over the wall: it is not a quick way }

class function TMonkey.Letter: Char;
begin
  Result := 'y';
end;

class function TMonkey.Art: string;
begin
  Result := 'monkey';
end;

function TMonkey.Fancy: Char;
begin
  Result := #0;
end;

function TMonkey.Speed: Single;
begin
  Result := 1.2 * Level.CatSpeed;
end;

function TMonkey.Print: Boolean;
begin
  Result := Level.Paw(X, Y + 4);
end;

function TMonkey.PaintTaste: Single;
begin
  Result := 0.9;
end;

function TMonkey.Roams: Boolean;
begin
  Result := False;   { what it wants is in there }
end;

function TMonkey.Rest: Single;
begin
  Result := 0.5 * Level.CatPause;
end;

{ from the grass to something inside: make for the nearest climbable bit of wall, not an exit }
procedure TMonkey.Via(var GX, GY: Integer);
var
  Side, P, NX, NY, AX, AY, BX, BY: Integer;
  D, Best: Single;
begin
  if not Level.InYard(FAtX, FAtY) or Level.InYard(GX, GY) then Exit;
  Best := MaxSingle;
  BX := GX; BY := GY;
  for Side := 0 to 3 do
    for P := 0 to Max(NodesX, NodesY) - 1 do
    begin
      case Side of
        0: begin NX := P; NY := (Level.CourseT * Cell - Cell div 2) div Grain; end;
        1: begin NX := P; NY := ((Level.CourseB + 1) * Cell + Cell div 2) div Grain; end;
        2: begin NX := (Level.CourseL * Cell - Cell div 2) div Grain; NY := P; end;
      else
        begin NX := ((Level.CourseR + 1) * Cell + Cell div 2) div Grain; NY := P; end;
      end;
      if not Level.InYard(NX, NY) or not Across(NX, NY, AX, AY) then Continue;
      { near to hand, and not the long way round to what it wants }
      D := Hypot(NX - FAtX, NY - FAtY) + 0.5 * Hypot(AX - GX, AY - GY);
      if D < Best then
      begin
        Best := D;
        BX := NX; BY := NY;
      end;
    end;
  GX := BX; GY := BY;
end;

function TMonkey.Across(PX, PY: Integer; out AX, AY: Integer): Boolean;
var
  L, T, R, B, OX, OY: Integer;
  NodeX, NodeY: Integer;
  Inside: Boolean;

  { the wall stands at Edge; a path's middle is half a square inside it, the grass as far out.
    Out is the way out of the course, -1 or 1 }
  procedure Side(var O: Integer; P, Edge, Out_: Integer);
  begin
    if Inside and (P = Edge - Out_ * Cell div 2) then O := Edge + Out_ * Cell div 2
    else if not Inside and (P = Edge + Out_ * Cell div 2) then O := Edge - Out_ * Cell div 2;
  end;

begin
  NodeX := PX; NodeY := PY;
  PX := PX * Grain; PY := PY * Grain;
  L := Level.CourseL * Cell; T := Level.CourseT * Cell;
  R := (Level.CourseR + 1) * Cell; B := (Level.CourseB + 1) * Cell;
  Inside := Level.OnCourse(NodeX, NodeY);
  OX := PX; OY := PY;
  if (PY >= T) and (PY <= B) then
  begin
    Side(OX, PX, L, -1);
    Side(OX, PX, R, 1);
  end;
  if (OX = PX) and (PX >= L) and (PX <= R) then
  begin
    Side(OY, PY, T, -1);
    Side(OY, PY, B, 1);
  end;
  AX := OX div Grain; AY := OY div Grain;
  if (OX = PX) and (OY = PY) then Exit(False);
  if Inside then Result := Level.InYard(AX, AY) else Result := Level.OnCourse(AX, AY);
end;

procedure TMonkey.Climb(AX, AY: Integer; Thrown: Boolean);
begin
  FFromX := X; FFromY := Y;
  FTargetX := AX; FTargetY := AY;
  FVault := ClimbTime;
  Cry := 'ook';
  FThrown := Thrown;
  FMoving := False;
  FShoved := False;
  FLook := 0;
  FRest := 0;
  if AX <> FAtX then FlipX := AX < FAtX;
end;

function TMonkey.Think(Dt: Single): Boolean;
var
  AX, AY: Integer;
  Part: Single;
begin
  if FVault > 0 then
  begin
    FVault := Max(0, FVault - Dt);
    Part := 1 - FVault / ClimbTime;
    Frame := 3;
    if Part < 0.3 then Part := Part / 0.3 / 2            { up }
    else if Part < 0.7 then
    begin
      Part := 0.5;                                       { perched on top }
      Frame := 2;
    end
    else Part := 0.5 + (Part - 0.7) / 0.3 / 2;           { and down }
    X := FFromX + (FTargetX * Grain - FFromX) * Part;
    Y := FFromY + (FTargetY * Grain - FFromY) * Part - 10 * Sin(Pi * Part);
    if FVault > 0 then Exit(False);
    X := FTargetX * Grain; Y := FTargetY * Grain;
    FAtX := FTargetX; FAtY := FTargetY;
    FStepX := X; FStepY := Y;
    if Level.Signed(FAtX, FAtY) then Trap
    else if FThrown and Level.InYard(FAtX, FAtY) then
    begin
      FRest := 0.5 * Level.CatPause;   { not put off for long }
      FInterest := 0;
    end
    else if FThrown then
    begin
      FRest := 1.5;
      FInterest := 0;
    end
    else
      FRest := 1;   { gets its breath back }
    Exit(Print);   { it lands with a slap }
  end;
  { on its way somewhere the other side of the wall: up and over at the first chance }
  if not FMoving and not FShoved and (FTrap <= 0) and (FRest <= 0) and (FLook <= 0) and (FInterest > 0) and
    (Level.InYard(FGoalX, FGoalY) <> Level.InYard(FAtX, FAtY)) and Across(FAtX, FAtY, AX, AY) then
  begin
    Climb(AX, AY, False);
    Exit(False);
  end;
  Result := inherited Think(Dt);
end;

procedure TMonkey.Shove(DX, DY: Single);
var
  AX, AY: Integer;
begin
  if (FVault > 0) or FShoved or (FTrap > 0) then Exit;
  { from the grass it takes a push towards the wall; from the path any push will do }
  if Across(FAtX, FAtY, AX, AY) and
    (Level.OnCourse(FAtX, FAtY) or ((AX - FAtX) * DX + (AY - FAtY) * DY > 0)) then Climb(AX, AY, True)
  else
    inherited;
end;

function TCat.Voice(Moment: TMoment): string;
const
  Says: array[TMoment] of string = ('purr', 'meow', 'yowl');
begin
  Result := Says[Moment];
end;

function TDog.Voice(Moment: TMoment): string;
begin
  if Moment = moRest then Result := 'woof' else Result := '';
end;

function TGoat.Voice(Moment: TMoment): string;
begin
  if Moment = moRest then Result := '' else Result := 'bleat';
end;

function TDuck.Voice(Moment: TMoment): string;
begin
  if Moment = moRest then Result := '' else Result := 'quack';
end;

function TMonkey.Voice(Moment: TMoment): string;
begin
  if Moment = moRest then Result := '' else Result := 'ook';
end;

function THedgehog.Voice(Moment: TMoment): string;
begin
  if Moment = moRise then Result := 'snuffle' else Result := '';
end;

function TGnome.Voice(Moment: TMoment): string;
begin
  if Moment = moRise then Result := 'scrape' else Result := '';
end;

function TCat.Print: Boolean;
begin
  Result := Level.Paw(X, Y + 4);
end;

constructor TDog.Spawn(ALevel: TLevel; AImage: TImage; C, R: Integer);
begin
  inherited;
  HalfW := 8; HalfH := 8;
end;

class function TDog.Letter: Char;
begin
  Result := 'd';
end;

class function TDog.Art: string;
begin
  Result := 'dog';
end;

class function TDog.FrameSize: Integer;
begin
  Result := 24;
end;

function TDog.PaintTaste: Single;
begin
  Result := 0.1;
end;

function TDog.Fancy: Char;
begin
  Result := 'o';
end;

function TDog.Speed: Single;
begin
  Result := Level.DogSpeed;
end;

function TDog.Stint: Single;
begin
  Result := 5 * Level.CatWalk;
end;

function TDog.Rest: Single;
begin
  Result := 0.5 * Level.CatPause;
end;

function TDog.Print: Boolean;
begin
  Result := Level.Paw(X, Y + 5, 1.6);
end;

procedure TDog.Shove(DX, DY: Single);
begin
  { it thinks this is a cuddle }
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
  FLook := Look;
  { out through a gate for a stroll on the grass }
  if (Length(Level.Gates) > 0) and Roams and (Random(100) < Level.Roam) then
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
  Tries, NX, NY, WX, WY: Integer;
  Fresh: Boolean;
begin
  for Tries := 1 to 2 do
  begin
    Fresh := FInterest <= 0;
    if Fresh then NewIdea;
    if not FAfterPaint then Level.NearestOpen(PainterX, PainterY, FGoalX, FGoalY);
    if Devoted and not FAfterPaint and (Hypot(FGoalX * Grain - X, FGoalY * Grain - Y) <= 14) then
    begin
      FLook := 0;
      FRest := Rest;
      FInterest := 0;
      if not FBeside then Cry := Voice(moRest);
      FBeside := True;
      Exit;
    end;
    WX := FGoalX; WY := FGoalY;
    Via(WX, WY);
    if Level.StepToward(FAtX, FAtY, WX, WY, NX, NY) then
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
  Cry := Voice(moPush);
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
  I := Level.NearestBait(Fancy, X, Y);
  if (I >= 0) and Level.NearestOpen(Level.Baits[I].X, Level.Baits[I].Y, GX, GY) then
  begin
    if Hypot(Level.Baits[I].X - X, Level.Baits[I].Y - Y) <= 9 then
    begin
      Level.Consume(I, Dt);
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
  if not FShoved and Busy(Dt) then Exit;
  { no love lost: the timid one makes off }
  if not FShoved and (Flock <> nil) then
    for I := 0 to Flock.Count - 1 do
      { any cat gives a dog a wide berth; only the timid one minds another cat }
      if (Flock[I] is TCat) and (Flock[I] <> Self) and (Timid or (Wary and (Flock[I] is TDog))) and
        (Hypot(TCat(Flock[I]).X - X, TCat(Flock[I]).Y - Y) < IfThen(Flock[I] is TDog, 34, 18)) then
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
    if FLook > Look - StandTime then Frame := 0 else Frame := 3;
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
    Cry := Voice(moRise);
    FStepX := X; FStepY := Y;
    Result := Print;
  end;

  DX := FTargetX * Grain - X;
  DY := FTargetY * Grain - Y;
  Dist := Hypot(DX, DY);
  if FShoved then Step := 200 * Dt else Step := Speed * Level.Pace * Dt;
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
      FRest := Rest * (0.5 + Random);
      if Rest > 0 then Cry := Voice(moRest);
      FStamina := Stint * (0.5 + Random);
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
  if Hypot(X - FStepX, Y - FStepY) >= Stride then
  begin
    FStepX := X; FStepY := Y;
    Result := Print or Result;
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
    Cry := Voice(moPush);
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
  Fancy;
  Choose;
end;

{ what it has a mind to do until its next mess: mostly, hang over the painter }
procedure TBird.Fancy;
begin
  FShadow := Random(100) < Level.Shadow;
  FPatience := 7;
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
  { not quite on top of him: a little to one side or the other, mostly above }
  FOffX := Random(49) - 24;
  FOffY := Random(33) - 24;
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
  { leading it over bare ground does not hold it for ever }
  FPatience := FPatience - Dt;
  if FPatience <= 0 then Fancy;
  if FAway > 0 then
  begin
    FAway := FAway - Dt;
    if FAway <= 0 then
    begin
      Fancy;
      Choose;
      Cry := 'caw';   { back again }
    end;
  end;
  { it follows as he moves, so he can lead it about }
  if FShadow and (FAway <= 0) and (PainterX > 0) then
  begin
    FGoX := PainterX + FOffX;
    FGoY := PainterY + FOffY;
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
      if Result then Cry := 'caw';
      if Result then
      begin
        FWait := 8 / Max(Level.Pace, 0.1);
        Fancy;
      end;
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
  Cry := 'caw';
end;

const
  Kinds: array[0..9] of TPestClass = (TCat, TGingerCat, TDog, TGoat, TDuck, TMonkey, THedgehog,
    TGnome, TMole, TBird);

function PestClass(Letter: Char): TPestClass;
var
  I: Integer;
begin
  for I := 0 to High(Kinds) do
    if Kinds[I].Letter = Letter then Exit(Kinds[I]);
  Result := nil;
end;

end.
