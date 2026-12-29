{ Watching Paint Dry: the title screen. }
unit game;

{$mode objfpc}{$H+}

interface

procedure RunGame;

implementation

uses
  SysUtils, mgApp, mgGfx, mgInput, uplay;

type
  TTitle = class(TScene)
  private
    FPainter, FCat: TImage;
    FClock: Single;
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
begin
  FClock := FClock + Dt;
  if Pressed(btFire) or Pressed(btStart) or PointerPressed then PushScene(TPlay.Create);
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
  DrawTextCentered(296, 'tap or press space');
end;

procedure RunGame;
var
  Config: TGameConfig;
begin
  Config := DefaultConfig;
  Config.Title := 'Watching Paint Dry';
  Config.Org := 'mythicalkingdom';
  Config.Name := 'mkpaintdry';
  Config.SplashSeconds := 0;   { the title screen is enough }
  RunApp(Config, TTitle.Create);
end;

end.
