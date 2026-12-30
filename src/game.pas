{ Watching Paint Dry: the title screen. }
unit game;

{$mode objfpc}{$H+}

interface

procedure RunGame;

implementation

uses
  SysUtils, mgApp, mgGfx, mgInput, uplay, umenu;

type
  TTitle = class(TScene)
  private
    FPainter, FCat: TImage;
    FClock: Single;
    FIdle: Single;       { time untouched; after a while it shows how to play }
    FPick: Integer;      { 0 play, 1 help }
  public
    constructor Create; override;
    procedure Enter; override;
    destructor Destroy; override;
    procedure Update(Dt: Single); override;
    procedure Draw; override;
  end;

constructor TTitle.Create;
begin
  inherited;
  Touch := False;
end;

procedure TTitle.Enter;
begin
  FPainter := TImage.Load('title-painter.bmp', 128, 128);
  FCat := TImage.Load('title-cat.bmp', 128, 128);
end;

destructor TTitle.Destroy;
begin
  FPainter.Free;
  FCat.Free;
  inherited;
end;

procedure TTitle.Update(Dt: Single);

  procedure Choose;
  begin
    FIdle := 0;
    if FPick = 1 then PushScene(THelp.Create)
    else if AskedLevel > 0 then PushScene(TPlay.CreateAt(AskedLevel))
    else if Difficulty < 0 then PushScene(TSkill.CreateAsk(True))
    else PushScene(TLevels.Create);
  end;

begin
  FClock := FClock + Dt;
  FIdle := FIdle + Dt;
  if Pressed(btLeft) or Pressed(btUp) then begin FPick := 0; FIdle := 0; end;
  if Pressed(btRight) or Pressed(btDown) then begin FPick := 1; FIdle := 0; end;
  if Pressed(btFire) or Pressed(btStart) then Choose
  else if PointerPressed then
  begin
    FIdle := 0;
    if OnButton(ScreenW div 2 - 128, 290, 112, PointerX, PointerY) then begin FPick := 0; Choose; end
    else if OnButton(ScreenW div 2 + 16, 290, 112, PointerX, PointerY) then begin FPick := 1; Choose; end;
  end
  else if FIdle >= 9 then
  begin
    FIdle := 0;
    PushScene(TPlay.CreateDemo);
  end;
end;

{ the name dries while you look at it }
procedure TTitle.Draw;
var
  S: Integer;
begin
  Clear($FF202030);
  S := Trunc(FClock / 2) mod 4;
  DrawTextCentered(64, 'WATCHING PAINT DRY', StageColour[S], 4);
  FPainter.Draw(ScreenW div 2 - 108, 142, Trunc(FClock * 2) and 1);
  { the cat sits by, as if butter would not melt }
  FCat.Draw(ScreenW div 2 - 18, 142, Trunc(FClock * 1.3) and 1);
  Button(ScreenW div 2 - 128, 290, 112, 'PLAY', FPick = 0);
  Button(ScreenW div 2 + 16, 290, 112, 'HELP', FPick = 1);
  DrawTextCentered(336, 'wait a moment to see how it is played', $FF70708C);
end;

procedure RunGame;
var
  Config: TGameConfig;
begin
  Config := DefaultConfig;
  Config.Title := 'Watching Paint Dry';
  Config.Org := 'mythicalkingdom';
  Config.Name := 'mkpaintdry';
  TouchPad := True;    { arrows to walk by, as on the desktop }
  PadLift := 18;       { clear of the hint line }
  Config.SplashSeconds := 0;   { the title screen is enough }
  RunApp(Config, TTitle.Create);
end;

end.
