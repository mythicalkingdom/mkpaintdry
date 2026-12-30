{ Choosing a level, and the pages of help. }
unit umenu;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, mgApp, mgGfx, mgInput, mgSprite, uplay;

type
  TLevels = class(TScene)
  private
    FPick, FShown: Integer;
    FName: string;
    function CellAt(N: Integer; out X, Y: Integer): Boolean;
  public
    constructor Create; override;
    procedure Update(Dt: Single); override;
    procedure Draw; override;
  end;

  { asked before the first game, and from the level screen after that }
  TSkill = class(TScene)
  private
    FPick: Integer;
    FThenPlay: Boolean;
  public
    constructor CreateAsk(ThenPlay: Boolean);
    procedure Update(Dt: Single); override;
    procedure Draw; override;
  end;

  THelp = class(TScene)
  private
    FPage: Integer;
    FImages: TStringList;
    procedure Picture(const Art: string; Size, X, Y: Integer);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Update(Dt: Single); override;
    procedure Draw; override;
  end;

{ a menu button; True when (PX, PY) is on it }
procedure Button(X, Y, W: Integer; const Text: string; Chosen: Boolean);
function OnButton(X, Y, W: Integer; PX, PY: Single): Boolean;

implementation

const
  PerRow = 8;
  CellW = 72;
  CellH = 56;

procedure Button(X, Y, W: Integer; const Text: string; Chosen: Boolean);
begin
  if Chosen then FillRect(X, Y, W, 28, $FFF0C848)
  else
  begin
    FillRect(X, Y, W, 28, $FF303048);
    FrameRect(X, Y, W, 28, $FF8088A8);
  end;
  if Chosen then DrawText(X + (W - 8 * Length(Text)) div 2, Y + 6, Text, $FF202030)
  else DrawText(X + (W - 8 * Length(Text)) div 2, Y + 6, Text);
end;

function OnButton(X, Y, W: Integer; PX, PY: Single): Boolean;
begin
  Result := (PX >= X) and (PX < X + W) and (PY >= Y) and (PY < Y + 28);
end;

{ ---- levels }

constructor TLevels.Create;
begin
  inherited;
  Touch := False;
  FPick := Min(Unlocked, LevelCount);
end;

function TLevels.CellAt(N: Integer; out X, Y: Integer): Boolean;
begin
  Result := (N >= 1) and (N <= LevelCount);
  X := (ScreenW - PerRow * CellW) div 2 + ((N - 1) mod PerRow) * CellW + 4;
  Y := 72 + ((N - 1) div PerRow) * CellH + 4;
end;

procedure TLevels.Update(Dt: Single);
var
  N, X, Y, Top: Integer;

  procedure Go;
  begin
    if FPick <= Unlocked then PushScene(TPlay.CreateAt(FPick));
  end;

begin
  Top := LevelCount;
  if Pressed(btLeft) then FPick := Max(1, FPick - 1);
  if Pressed(btRight) then FPick := Min(Top, FPick + 1);
  if Pressed(btUp) and (FPick > PerRow) then Dec(FPick, PerRow);
  if Pressed(btDown) then FPick := Min(Top, FPick + PerRow);
  if Pressed(btFire) or Pressed(btStart) then Go;
  if Pressed(btAlt) then PushScene(TSkill.CreateAsk(False));
  if PointerPressed then
  begin
    if OnButton(16, 320, 96, PointerX, PointerY) then PopScene
    else if OnButton(528, 320, 96, PointerX, PointerY) then PushScene(TSkill.CreateAsk(False))
    else
      for N := 1 to Top do
      begin
        CellAt(N, X, Y);
        if (PointerX >= X) and (PointerX < X + CellW - 8) and (PointerY >= Y) and (PointerY < Y + CellH - 8) then
        begin
          FPick := N;
          Go;
        end;
      end;
  end;
end;

procedure TLevels.Draw;
var
  N, X, Y, Open: Integer;
  S: string;
begin
  Clear($FF202030);
  DrawTextCentered(20, 'CHOOSE A LEVEL', $FFF0C848, 2);
  Open := Unlocked;
  for N := 1 to LevelCount do
  begin
    CellAt(N, X, Y);
    S := IntToStr(N);
    if N <= Open then FillRect(X, Y, CellW - 8, CellH - 8, $FF3C6C48)
    else FillRect(X, Y, CellW - 8, CellH - 8, $FF303040);
    if N = FPick then
    begin
      FrameRect(X - 2, Y - 2, CellW - 4, CellH - 4, $FFF0C848);
      FrameRect(X - 3, Y - 3, CellW - 2, CellH - 2, $FFF0C848);
    end;
    if N <= Open then DrawText(X + (CellW - 8 - 16 * Length(S)) div 2, Y + 8, S, $FFFFFFFF, 2)
    else
    begin
      DrawText(X + (CellW - 8 - 8 * Length(S)) div 2, Y + 4, S, $FF70708C);
      { a padlock }
      FrameRect(X + 27, Y + 23, 10, 10, $FF70708C);
      FillRect(X + 24, Y + 30, 16, 12, $FF70708C);
    end;
  end;
  if FShown <> FPick then
  begin
    FShown := FPick;
    FName := LevelName(FPick);
  end;
  if FPick <= Open then DrawTextCentered(284, IntToStr(FPick) + ': ' + FName, $FFF0C848)
  else DrawTextCentered(284, 'locked: pass level ' + IntToStr(FPick - 1) + ' to open it', $FFA8ACB8);
  Button(16, 320, 96, 'BACK', False);
  Button(528, 320, 96, DifficultyName[Max(0, Difficulty)], False);
  if TouchSeen then DrawText(128, 326, 'tap a level to play', $FFA8ACB8)
  else DrawText(128, 326, 'space or tap: play     X: difficulty', $FFA8ACB8);
end;

{ ---- difficulty }

constructor TSkill.CreateAsk(ThenPlay: Boolean);
begin
  Create;
  Touch := False;
  FThenPlay := ThenPlay;
  if Difficulty < 0 then FPick := 1 else FPick := Difficulty;
end;

procedure TSkill.Update(Dt: Single);
var
  I: Integer;

  procedure Take(N: Integer);
  begin
    SetDifficulty(N);
    PopScene;     { the title stays underneath, for Back }
    if FThenPlay then PushScene(TLevels.Create);
  end;

begin
  if Pressed(btUp) or Pressed(btLeft) then FPick := Max(0, FPick - 1);
  if Pressed(btDown) or Pressed(btRight) then FPick := Min(2, FPick + 1);
  if Pressed(btFire) or Pressed(btStart) then Take(FPick)
  else if PointerPressed then
    for I := 0 to 2 do
      if OnButton(ScreenW div 2 - 80, 100 + I * 64, 160, PointerX, PointerY) then Take(I);
end;

procedure TSkill.Draw;
const
  Says: array[0..2] of string = ('slower animals and more time', 'as the levels were made',
    'quicker animals and less time');
var
  I: Integer;
begin
  Clear($FF202030);
  DrawTextCentered(40, 'HOW HARD?', $FFF0C848, 2);
  for I := 0 to 2 do
  begin
    Button(ScreenW div 2 - 80, 100 + I * 64, 160, DifficultyName[I], FPick = I);
    DrawTextCentered(100 + I * 64 + 34, Says[I], $FFA8ACB8);
  end;
  DrawTextCentered(324, 'you can change this later on the level screen', $FF70708C);
end;

{ ---- help }

type
  TLine = record Page: Integer; Art: string; Size: Integer; Text: string; end;

const
  Pages = 6;
  Titles: array[0..Pages - 1] of string = ('THE JOB', 'CONTROLS', 'SIGNS AND EXITS', 'TOOLS',
    'ANIMALS', 'MORE ANIMALS');

  Lines: array[0..71] of TLine = (
    (Page: 0; Art: ''; Size: 0; Text: 'Paint every path, then keep it clean until it has all dried.'),
    (Page: 0; Art: ''; Size: 0; Text: ''),
    (Page: 0; Art: ''; Size: 0; Text: 'First you PAINT. The animals are lazy then: watch them and learn.'),
    (Page: 0; Art: ''; Size: 0; Text: 'When every path is painted you GUARD it until nothing is wet.'),
    (Page: 0; Art: ''; Size: 0; Text: ''),
    (Page: 0; Art: ''; Size: 0; Text: 'A coat goes purple, blue, teal, then yellow when dry.'),
    (Page: 0; Art: ''; Size: 0; Text: 'Animals cannot harm dry paint. A touch up takes a while to dry.'),
    (Page: 0; Art: ''; Size: 0; Text: 'A stretch from one junction to the next counts only when all of'),
    (Page: 0; Art: ''; Size: 0; Text: 'it is painted, with no prints or mess. Spots still to do blink.'),
    (Page: 0; Art: ''; Size: 0; Text: ''),
    (Page: 0; Art: ''; Size: 0; Text: 'Run out of time and you lose a life. You have three.'),
    (Page: 0; Art: ''; Size: 0; Text: 'Passing a level unlocks the next one.'),
    (Page: 0; Art: ''; Size: 0; Text: 'Easy, medium or hard changes the animals'' speed and the clock.'),
    (Page: 1; Art: ''; Size: 0; Text: 'Walk           arrow keys or WASD / stick or d-pad'),
    (Page: 1; Art: ''; Size: 0; Text: 'Use a tool     Space / gamepad A'),
    (Page: 1; Art: ''; Size: 0; Text: 'Sign           X / gamepad B'),
    (Page: 1; Art: ''; Size: 0; Text: 'Pause          Enter or P / Start'),
    (Page: 1; Art: ''; Size: 0; Text: 'Leave          Escape / Back'),
    (Page: 1; Art: ''; Size: 0; Text: ''),
    (Page: 1; Art: ''; Size: 0; Text: 'On a touch screen:'),
    (Page: 1; Art: ''; Size: 0; Text: '  walk         the arrows at the lower left'),
    (Page: 1; Art: ''; Size: 0; Text: '  sign         tap the upper right'),
    (Page: 1; Art: ''; Size: 0; Text: '  tool         tap the lower right'),
    (Page: 1; Art: ''; Size: 0; Text: ''),
    (Page: 1; Art: ''; Size: 0; Text: 'You keep to the paths. Bends are followed for you; at a'),
    (Page: 1; Art: ''; Size: 0; Text: 'junction, hold the way you want to go.'),
    (Page: 2; Art: ''; Size: 0; Text: 'WET PAINT SIGNS stop animals. Set one where you stand, and'),
    (Page: 2; Art: ''; Size: 0; Text: 'press again beside it to pick it up.'),
    (Page: 2; Art: ''; Size: 0; Text: 'Push an animal into one and it is trapped for a few seconds.'),
    (Page: 2; Art: ''; Size: 0; Text: ''),
    (Page: 2; Art: ''; Size: 0; Text: 'CARDBOARD signs (later levels) sag and fall apart, and are'),
    (Page: 2; Art: ''; Size: 0; Text: 'then gone. Pick one up and set it again to make it good.'),
    (Page: 2; Art: ''; Size: 0; Text: ''),
    (Page: 2; Art: ''; Size: 0; Text: 'The course is walled, with EXITS. Animals come and go by them,'),
    (Page: 2; Art: ''; Size: 0; Text: 'and so can you. A sign set while standing at an exit goes'),
    (Page: 2; Art: ''; Size: 0; Text: 'across it and shuts it, leaving the path clear.'),
    (Page: 2; Art: ''; Size: 0; Text: ''),
    (Page: 2; Art: ''; Size: 0; Text: 'Push an animal past an exit and it bolts out.'),
    (Page: 3; Art: 'noisemaker'; Size: 32; Text: 'NOISEMAKER  sends off the bird and curls up a hedgehog.'),
    (Page: 3; Art: ''; Size: 0; Text: 'It takes a few seconds to recharge.'),
    (Page: 3; Art: ''; Size: 0; Text: ''),
    (Page: 3; Art: 'milk'; Size: 20; Text: 'SAUCER OF MILK  cats that smell it walk over and drink.'),
    (Page: 3; Art: ''; Size: 0; Text: ''),
    (Page: 3; Art: 'bone'; Size: 20; Text: 'BONE  the dog that smells it walks over to chew.'),
    (Page: 3; Art: ''; Size: 0; Text: ''),
    (Page: 3; Art: ''; Size: 0; Text: 'Tools lie on the grass. You carry one at a time; taking another'),
    (Page: 3; Art: ''; Size: 0; Text: 'leaves the first in its place. A circle shows how far a saucer'),
    (Page: 3; Art: ''; Size: 0; Text: 'or bone is smelt. Empty ones go back where you found them.'),
    (Page: 4; Art: 'cat-grey'; Size: 20; Text: 'GREY CAT follows you. Walk into it to shoo it.'),
    (Page: 4; Art: ''; Size: 0; Text: ''),
    (Page: 4; Art: 'cat'; Size: 20; Text: 'GINGER CAT goes for wet paint, and avoids the grey one.'),
    (Page: 4; Art: ''; Size: 0; Text: 'Cats sit often. They point before they set off.'),
    (Page: 4; Art: ''; Size: 0; Text: ''),
    (Page: 4; Art: 'dog'; Size: 24; Text: 'DOG adores you and cannot be pushed. Cats avoid it.'),
    (Page: 4; Art: ''; Size: 0; Text: 'A play bow means it is about to set off.'),
    (Page: 4; Art: ''; Size: 0; Text: ''),
    (Page: 4; Art: 'goat'; Size: 20; Text: 'GOAT eats your signs. It can be pushed.'),
    (Page: 4; Art: ''; Size: 0; Text: ''),
    (Page: 4; Art: 'duck'; Size: 20; Text: 'DUCKS: the ducklings follow exactly where mother has been.'),
    (Page: 4; Art: ''; Size: 0; Text: 'Push her and they all go.'),
    (Page: 4; Art: ''; Size: 0; Text: ''),
    (Page: 5; Art: 'monkey'; Size: 20; Text: 'MONKEY climbs the outer wall, slowly. A push beside the wall'),
    (Page: 5; Art: ''; Size: 0; Text: 'tips it over; you must go round by an exit.'),
    (Page: 5; Art: ''; Size: 0; Text: ''),
    (Page: 5; Art: 'hedgehog'; Size: 20; Text: 'HEDGEHOG is slow, cannot be pushed and smears widely.'),
    (Page: 5; Art: ''; Size: 0; Text: ''),
    (Page: 5; Art: 'mole'; Size: 20; Text: 'MOLE stirs a mound before popping up: stamp on it.'),
    (Page: 5; Art: ''; Size: 0; Text: ''),
    (Page: 5; Art: 'gnome'; Size: 20; Text: 'GARDEN GNOME moves only while you walk away from it.'),
    (Page: 5; Art: ''; Size: 0; Text: ''),
    (Page: 5; Art: 'bird'; Size: 32; Text: 'BIRD flies over all and likes to hang over you. Lead it away.'),
    (Page: 5; Art: ''; Size: 0; Text: ''));

constructor THelp.Create;
begin
  inherited;
  Touch := False;
  FImages := TStringList.Create;
end;

destructor THelp.Destroy;
var
  I: Integer;
begin
  for I := 0 to FImages.Count - 1 do FImages.Objects[I].Free;
  FImages.Free;
  inherited;
end;

procedure THelp.Picture(const Art: string; Size, X, Y: Integer);
var
  I: Integer;
begin
  I := FImages.IndexOf(Art);
  if I < 0 then I := FImages.AddObject(Art, TImage.Load(Art + '.bmp', Size, Size));
  TImage(FImages.Objects[I]).Draw(X - Size div 2, Y - Size div 2);
end;

procedure THelp.Update(Dt: Single);
begin
  if Pressed(btLeft) then FPage := (FPage + Pages - 1) mod Pages;
  if Pressed(btRight) or Pressed(btFire) or Pressed(btStart) then FPage := (FPage + 1) mod Pages;
  if PointerPressed then
    if OnButton(16, 324, 96, PointerX, PointerY) then PopScene
    else if OnButton(424, 324, 96, PointerX, PointerY) then FPage := (FPage + Pages - 1) mod Pages
    else FPage := (FPage + 1) mod Pages;
end;

procedure THelp.Draw;
var
  I, Y: Integer;
begin
  Clear($FF202030);
  DrawTextCentered(12, Titles[FPage], $FFF0C848, 2);
  Y := 52;
  for I := 0 to High(Lines) do
    if Lines[I].Page = FPage then
    begin
      { a picture sits beside the line that names it }
      if Lines[I].Art <> '' then Picture(Lines[I].Art, Lines[I].Size, 40, Y + 10);
      if (FPage >= 3) then DrawText(72, Y, Lines[I].Text) else DrawText(64, Y, Lines[I].Text);
      { blank lines between pictured entries are half height }
      if (Lines[I].Text = '') and (FPage >= 3) then Inc(Y, 8) else Inc(Y, 18);
    end;
  Button(16, 324, 96, 'BACK', False);
  Button(424, 324, 96, '< PAGE', False);
  Button(528, 324, 96, 'PAGE >', False);
  DrawText(128, 330, Format('%d of %d', [FPage + 1, Pages]), $FFA8ACB8);
end;

end.
