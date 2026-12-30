{ Playing a level. }
unit uplay;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, SDL3, mgApp, mgGfx, mgInput, mgSprite, mgSound, mgTiles, mgStore,
  ulevel, upests, ushapes;

const
  StageColour: array[0..3] of TColor = ($FF7438A8, $FF3C64C8, $FF2CA0A4, $FFF0C848);

const
  CallName: array[0..12] of string = ('meow', 'purr', 'yowl', 'woof', 'bleat', 'munch', 'quack', 'ook',
    'snuffle', 'squeak', 'scrape', 'rumble', 'caw');

type
  TState = (stReady, stPlaying, stInspect, stWon, stLost);

  TPlay = class(TScene)
  private
    FLevel: TLevel;
    FMap: TTileMap;
    FImages: TStringList;           { art name -> TImage, kept from level to level }
    FSprites: TSpriteList;
    FPainter: TSprite;
    FDirX, FDirY: Single;           { the way the painter last walked }
    FLaneX, FLaneY: Integer;        { the way being walked along the paths }
    FOut: Boolean;                  { the painter is out on the grass }
    FWall: PSDL_Texture;            { the paint: one texel a patch }
    FBarriers: PSDL_Texture;        { walls, bushes and rocks, one texel a pixel }
    FTexels: array of LongWord;
    FSwish, FSquelch: Single;       { time until those sounds may be heard again }
    FTool: TTool;
    FSignsHeld: Integer;            { wet paint signs not yet set down }
    FTrayY: Single;                 { where they wait, below the paths }
    { tools lying about; Kind = tlNone for a place now empty }
    FItems: array of record Kind: TTool; X, Y: Single; Armed: Boolean; end;
    FHomeX, FHomeY: Single;         { where the bait in hand was got }
    FBaitArmed, FHasTools: Boolean;
    FState: TState;
    FNumber, FLives: Integer;
    FTimeLeft, FWait, FCooldown, FRing, FClock, FRingX, FRingY: Single;
    FBrush, FPrints, FNoise, FPickUp, FWin, FLose, FClatter: TSound;
    FCalls: array[0..High(CallName)] of TSound;
    FCallWait: array[0..High(CallName)] of Single;   { so that none chatters }
    function Image(const Name: string; Size: Integer = 32): TImage;
    procedure FollowPath(Dt: Single);
    procedure Load;
    procedure Unload;
    procedure Play_(Dt: Single);
    procedure UseTool;
    procedure UseSign;
    procedure Speak(Pest: TPest);
    procedure AddPest(Kind: TPestClass; C, R: Integer);
    procedure AddItem(Kind: TTool; X, Y: Single);
    procedure Tools(Dt: Single);
    procedure DrawSigns;
    procedure DrawTracks;
    procedure DrawFence;
    procedure DrawStars;
    procedure MakeBarriers;
    procedure DrawPaint;
    procedure DrawField;
    procedure DrawBrush;
    function Percent: Integer;
    procedure DrawStatus;
    procedure Message_(const Head, Line: string);
  public
    constructor Create; override;
    procedure Enter; override;
    destructor Destroy; override;
    procedure Update(Dt: Single); override;
    procedure Draw; override;
    procedure Suspend; override;
  end;

implementation

const
  BaitLetter: array[tlMilk..tlBone] of Char = ('m', 'o');

const
  Bar = 40;           { height of the status bar above the field }
  Lives = 3;

{ the text of levelN.txt, '' when there is none }
function LevelText(N: Integer): string;
var
  Data: Pointer;
  Size: {$ifdef CPU64} QWord {$else} LongWord {$endif};
begin
  Result := '';
  Data := SDL_LoadFile(PAnsiChar(AnsiString(AssetPath('level' + IntToStr(N) + '.txt'))), @Size);
  if Data = nil then Exit;
  SetString(Result, PAnsiChar(Data), Size);
  SDL_free(Data);
end;

{ --level 3 (or --level=3) on the command line starts there, for trying a level out }
function FirstLevel: Integer;
var
  I: Integer;
  S: string;
begin
  Result := 1;
  for I := 1 to ParamCount do
  begin
    S := ParamStr(I);
    if (S = '--level') and (I < ParamCount) then Result := StrToIntDef(ParamStr(I + 1), 1)
    else if Copy(S, 1, 8) = '--level=' then Result := StrToIntDef(Copy(S, 9, 9), 1);
  end;
  if LevelText(Result) = '' then
  begin
    WriteLn('no level ', Result, ': starting at 1');
    Result := 1;
  end;
end;

constructor TPlay.Create;
var
  I: Integer;
begin
  inherited;
  FNumber := FirstLevel;
  TouchAlt := True;     { upper right of a touch screen: signs }
  FLives := Lives;
end;

function TPlay.Image(const Name: string; Size: Integer): TImage;
var
  I: Integer;
begin
  I := FImages.IndexOf(Name);
  if I >= 0 then Exit(TImage(FImages.Objects[I]));
  Result := TImage.Load(Name + '.bmp', Size, Size);
  FImages.AddObject(Name, Result);
end;

procedure TPlay.Enter;
var
  I: Integer;
begin
  FImages := TStringList.Create;
  FBrush := TSound.Tone(500, 1400, 70, wvNoise, 0.04);
  FPrints := TSound.Tone(180, 90, 120, wvTriangle, 0.25);
  FNoise := TSound.Tone(1200, 300, 350, wvSquare, 0.12);
  FPickUp := TSound.Tone(500, 1000, 120, wvSquare, 0.08);
  FWin := TSound.Tone(400, 900, 600, wvSquare, 0.1);
  FLose := TSound.Tone(400, 60, 600, wvTriangle, 0.3);
  FClatter := TSound.Load('snd-clatter.wav');
  for I := 0 to High(CallName) do FCalls[I] := TSound.Load('snd-' + CallName[I] + '.wav');
  SetLength(FTexels, PCols * PRows);
  FWall := SDL_CreateTexture(Renderer, SDL_PIXELFORMAT_ARGB8888, SDL_TEXTUREACCESS_STREAMING,
    PCols, PRows);
  if FWall = nil then raise Exception.Create('paint texture: ' + StrPas(SDL_GetError));
  SDL_SetTextureBlendMode(FWall, SDL_BLENDMODE_BLEND);
  SDL_SetTextureScaleMode(FWall, SDL_SCALEMODE_NEAREST);
  Load;
end;

destructor TPlay.Destroy;
var
  I: Integer;
begin
  Unload;
  if FWall <> nil then SDL_DestroyTexture(FWall);
  if FBarriers <> nil then SDL_DestroyTexture(FBarriers);
  if FImages <> nil then
    for I := 0 to FImages.Count - 1 do FImages.Objects[I].Free;
  FImages.Free;
  FClatter.Free;
  FBrush.Free; FPrints.Free; FNoise.Free; FPickUp.Free; FWin.Free; FLose.Free;
  for I := 0 to High(CallName) do FCalls[I].Free;
  inherited;
end;

procedure TPlay.Unload;
begin
  FreeAndNil(FSprites);
  FreeAndNil(FMap);
  FreeAndNil(FLevel);
end;

procedure TPlay.Load;
var
  I, C, R, Lowest: Integer;
  Pest: TPestClass;
begin
  Unload;
  FLevel := TLevel.Parse(LevelText(FNumber));
  FMap := TTileMap.Create(FLevel.Ground, Cell);
  FMap.SetImage('.', Image('grass', Cell));
  { grass everywhere; the scenery is drawn over it as shapes of its own }
  FMap.SetImage('#', Image('grass', Cell));
  FMap.SetImage('T', Image('grass', Cell));
  FMap.SetImage('R', Image('grass', Cell));
  MakeBarriers;

  FSprites := TSpriteList.Create;
  FPainter := FSprites.Add(TSprite.Create(Image('painter'), FMap.CentreOf(FLevel.StartC),
    FMap.CentreOf(FLevel.StartR)));
  { what the animals bump into }
  FPainter.HalfW := 6;
  FPainter.HalfH := 6;
  FDirX := 1; FDirY := 0;
  FLaneX := 0; FLaneY := 0;
  FOut := False;
  SetLength(FItems, 0);
  FHasTools := False;
  for I := 0 to High(FLevel.Spawns) do
    with FLevel.Spawns[I] do
    begin
      Pest := PestClass(Kind);
      if Pest <> nil then
        AddPest(Pest, C, R)
      else if Kind = 'n' then
        AddItem(tlNoisemaker, C * Cell + Cell / 2, R * Cell + Cell / 2)
      else if Kind = 'm' then
        AddItem(tlMilk, C * Cell + Cell / 2, R * Cell + Cell / 2)
      else if Kind = 'o' then
        AddItem(tlBone, C * Cell + Cell / 2, R * Cell + Cell / 2)
      else
        raise Exception.Create('level: unknown letter ' + Kind);
    end;
  FTool := tlNone;
  FSignsHeld := FLevel.SignCount;
  Lowest := 0;
  for C := 0 to Cols - 1 do
    for R := 0 to Rows - 1 do
      if FLevel.PartOf(C, R) >= 0 then Lowest := Max(Lowest, R);
  FTrayY := Min(ScreenH - 18, (Lowest + 2) * Cell + Bar + 18);
  FTimeLeft := FLevel.TimeLimit;
  FCooldown := 0; FRing := 0;
  FState := stReady;
  FWait := 0.5;
end;

procedure TPlay.MakeBarriers;
var
  Pix: TPixels;
begin
  if FBarriers = nil then
  begin
    FBarriers := SDL_CreateTexture(Renderer, SDL_PIXELFORMAT_ARGB8888, SDL_TEXTUREACCESS_STATIC,
      Width, Height);
    if FBarriers = nil then raise Exception.Create('barrier texture: ' + StrPas(SDL_GetError));
    SDL_SetTextureBlendMode(FBarriers, SDL_BLENDMODE_BLEND);
    SDL_SetTextureScaleMode(FBarriers, SDL_SCALEMODE_NEAREST);
  end;
  DrawBarriers(FLevel, Pix);
  SDL_UpdateTexture(FBarriers, nil, @Pix[0], Width * 4);
end;

procedure TPlay.UseTool;
var
  I: Integer;
begin
  if (FTool = tlNone) or (FCooldown > 0) then Exit;
  if FTool in [tlMilk, tlBone] then
  begin
    { set it down where he stands; whoever likes it will find it }
    FLevel.PutBait(BaitLetter[FTool], FPainter.X, FPainter.Y, FHomeX, FHomeY);
    FTool := tlNone;
    FBaitArmed := False;
    FPickUp.Play;
    Exit;
  end;
  FCooldown := FLevel.Recharge;
  FRing := 0.4;
  FRingX := FPainter.X; FRingY := FPainter.Y;
  FNoise.Play;
  for I := 0 to FSprites.Count - 1 do
    if FSprites[I] is TPest then TPest(FSprites[I]).Scare(FTool, FRingX, FRingY);
end;

procedure TPlay.Speak(Pest: TPest);
var
  I: Integer;
begin
  if Pest.Cry = '' then Exit;
  for I := 0 to High(CallName) do
    if (CallName[I] = Pest.Cry) and (FCallWait[I] <= 0) then
    begin
      FCalls[I].Play;
      FCallWait[I] := 1.2;
    end;
  Pest.Cry := '';
end;

procedure TPlay.AddPest(Kind: TPestClass; C, R: Integer);
var
  Animal: TPest;
  Young: TDuckling;
  I: Integer;
begin
  Animal := TPest(FSprites.Add(Kind.Spawn(FLevel, Image(Kind.Art, Kind.FrameSize), C, R)));
  if Animal is TDuck then
    for I := 1 to 3 do
    begin
      Young := TDuckling(FSprites.Add(TDuckling.Spawn(FLevel, Image(TDuckling.Art, TDuckling.FrameSize), C, R)));
      Young.Mother := TDuck(Animal);
      Young.Place := I;
    end;
end;

procedure TPlay.AddItem(Kind: TTool; X, Y: Single);
var
  N: Integer;
begin
  N := Length(FItems);
  SetLength(FItems, N + 1);
  FItems[N].Kind := Kind;
  FItems[N].X := X; FItems[N].Y := Y;
  FItems[N].Armed := True;
  FHasTools := True;
end;

{ picking up, and saucers and bones coming home when they are finished }
procedure TPlay.Tools(Dt: Single);
var
  I, J: Integer;
  Gap, HX, HY: Single;
  Swap: TTool;
  Kind: Char;
begin
  for I := 0 to High(FItems) do
  begin
    Gap := Hypot(FPainter.X - FItems[I].X, FPainter.Y - FItems[I].Y);
    if Gap > 20 then FItems[I].Armed := True
    { one tool at a time: picking one up leaves the other in its place }
    else if (Gap < 12) and FItems[I].Armed and (FItems[I].Kind <> tlNone) then
    begin
      Swap := FTool;
      FTool := FItems[I].Kind;
      FItems[I].Kind := Swap;
      FItems[I].Armed := False;
      if FTool in [tlMilk, tlBone] then
      begin
        FHomeX := FItems[I].X; FHomeY := FItems[I].Y;
      end;
      FPickUp.Play;
    end;
  end;

  { a bait set down can be taken up again, once he has stepped away from it }
  if not FBaitArmed then
  begin
    FBaitArmed := True;
    for I := 0 to High(FLevel.Baits) do
      if Hypot(FPainter.X - FLevel.Baits[I].X, FPainter.Y - FLevel.Baits[I].Y) <= 16 then
        FBaitArmed := False;
  end
  else if (FTool = tlNone) and FLevel.TakeBait(FPainter.X, FPainter.Y, Kind, HX, HY) then
  begin
    if Kind = 'o' then FTool := tlBone else FTool := tlMilk;
    FHomeX := HX; FHomeY := HY;
    FPickUp.Play;
  end;

  { finished ones go back to where they were got, as good as new }
  J := 0;
  while J <= High(FLevel.Baits) do
    if (FLevel.Baits[J].Left <= 0) and FLevel.TakeEmpty(J, Kind, HX, HY) then
    begin
      if Kind = 'o' then AddItem(tlBone, HX, HY) else AddItem(tlMilk, HX, HY);
    end
    else Inc(J);
end;

{ pick up the sign underfoot, or else set one down }
procedure TPlay.UseSign;
begin
  if FLevel.TakeSign(FPainter.X, FPainter.Y) then
    Inc(FSignsHeld)
  else if FSignsHeld > 0 then
  begin
    FLevel.SetSign(FPainter.X, FPainter.Y);
    Dec(FSignsHeld);
  end
  else
    Exit;
  FPickUp.Play;
end;

{ on the paths the painter keeps to the middle and turns as asked; through an exit he is free }
procedure TPlay.FollowPath(Dt: Single);
var
  X, Y: Single;
begin
  X := FPainter.X; Y := FPainter.Y;
  FLevel.Walk(X, Y, FLaneX, FLaneY, FOut, Sign(AxisX), Sign(AxisY), FLevel.PainterSpeed * Dt);
  FPainter.X := X; FPainter.Y := Y;
end;

procedure TPlay.Play_(Dt: Single);
var
  I: Integer;
  OldX, OldY, DX: Single;
  Pest: TPest;
begin
  FTimeLeft := FTimeLeft - Dt;
  FLevel.Dry(Dt);
  { cardboard gives out, and that one is gone }
  if FLevel.AgeSigns(Dt) > 0 then FClatter.Play;
  if FCooldown > 0 then FCooldown := FCooldown - Dt;
  if FSwish > 0 then FSwish := FSwish - Dt;
  if FSquelch > 0 then FSquelch := FSquelch - Dt;
  for I := 0 to High(FCallWait) do
    if FCallWait[I] > 0 then FCallWait[I] := FCallWait[I] - Dt;

  DX := AxisX;
  OldX := FPainter.X; OldY := FPainter.Y;
  FollowPath(Dt);
  if DX < 0 then FPainter.FlipX := True;
  if DX > 0 then FPainter.FlipX := False;

  { the brush only paints while it is being dragged }
  if Hypot(FPainter.X - OldX, FPainter.Y - OldY) > 0.1 then
  begin
    FDirX := FPainter.X - OldX;
    FDirY := FPainter.Y - OldY;
    FPainter.Frame := Trunc(FClock * 8) and 1;
    I := FLevel.Drag(FPainter.X, FPainter.Y);
    if (I > 0) and (FSwish <= 0) then
    begin
      FBrush.Play;
      FSwish := 0.2;
    end;
  end
  else
    FPainter.Frame := 0;

  Tools(Dt);
  if Pressed(btFire) then UseTool;
  if Pressed(btAlt) then UseSign;

  for I := 0 to FSprites.Count - 1 do
    if FSprites[I] is TPest then
    begin
      Pest := TPest(FSprites[I]);
      if Pest.Overlaps(FPainter) then Pest.Shove(Pest.X - FPainter.X, Pest.Y - FPainter.Y);
      Pest.Flock := FSprites;
      Pest.PainterX := FPainter.X;
      Pest.PainterY := FPainter.Y;
      if Pest.Think(Dt) and (FSquelch <= 0) then
      begin
        FPrints.Play;
        FSquelch := 0.35;
      end;
      Speak(Pest);
    end;

  if not FLevel.Guarding and (FLevel.PartsPainted = FLevel.Parts) then
  begin
    { all painted: a breath, then guard it }
    FLevel.StartGuard;
    FTimeLeft := FLevel.WetFor + 0.1;
    FState := stInspect;
    FWait := 2;
    FWin.Play;
  end
  else if FLevel.Done then
  begin
    FState := stWon;
    FWait := 1;
    FWin.Play;
  end
  { time up: it fails unless it would pass, in which case the last wet bits are waited for }
  else if (FTimeLeft <= 0) and not FLevel.Clean then
  begin
    FTimeLeft := 0;
    Dec(FLives);
    FState := stLost;
    FWait := 1;
    FLose.Play;
  end;
end;

procedure TPlay.Update(Dt: Single);
var
  Go: Boolean;
begin
  if Pressed(btStart) then PushScene(TPauseScene.Create);
  FClock := FClock + Dt;
  if FRing > 0 then FRing := FRing - Dt;
  if FWait > 0 then FWait := FWait - Dt;
  Go := (FWait <= 0) and (Pressed(btFire) or PointerPressed);
  case FState of
    stReady:
      if Go or ((FWait <= 0) and ((AxisX <> 0) or (AxisY <> 0))) then FState := stPlaying;
    stPlaying:
      Play_(Dt);
    stInspect:
      if FWait <= 0 then FState := stPlaying;
    stWon:
      if Go then
        if LevelText(FNumber + 1) <> '' then
        begin
          Inc(FNumber);
          Load;
        end
        else
          PopScene;
    stLost:
      if Go then
        if FLives > 0 then Load else PopScene;
  end;
end;

{ the paths as one picture: nothing shows where the patches are until paint is on them }
procedure TPlay.DrawPaint;
var
  X, Y, I, S: Integer;
  C: LongWord;
  Hunt: Boolean;
  Dst: TSDL_FRect;


  function Open_(AX, AY: Integer): Boolean;   { plain ground }
  begin
    Result := FLevel.Paint[AX, AY] = ptNone;
  end;

  function Edge: Boolean;   { the rim of the paths }
  begin
    Result := (X = 0) or (Y = 0) or (X = PCols - 1) or (Y = PRows - 1);
    if not Result then
      Result := Open_(X - 1, Y) or Open_(X + 1, Y) or Open_(X, Y - 1) or Open_(X, Y + 1);
  end;

begin
  { when nearly done, the spots still to do blink }
  { while guarding, any damage blinks }
  Hunt := (FState = stPlaying) and
    (FLevel.Guarding or ((FLevel.Parts - FLevel.PartsPainted) * 6 <= FLevel.Parts)) and
    (Trunc(FClock * 3) and 1 = 0);
  I := 0;
  for Y := 0 to PRows - 1 do
    for X := 0 to PCols - 1 do
    begin
      case FLevel.Paint[X, Y] of
        ptNone: C := 0;
        ptBare:
          if (X * 37 + Y * 91 + X * Y) mod 29 = 0 then C := $FFC4B9A0 else C := $FFD0C6B0;
        ptCoated:
          begin
            S := FLevel.Stage(X, Y);
            C := StageColour[S];
            { streaks of shine on wet paint }
            if (S = 0) and ((X + Y) mod 23 < 2) then C := $FF9C6CC8
            else if (S = 1) and ((X + Y) mod 23 = 0) then C := $FF6C90DC;
          end;
        ptMess: C := $FFF0F0E8;
      else
        C := $FF5C4030;   { paws }
      end;
      if C <> 0 then
      begin
        if Hunt and FLevel.Unpainted(X, Y) and not FLevel.SquarePainted(X div Sub, Y div Sub) then
          C := $FFF05038
        else if Edge then C := $FF8C8070;
      end;
      FTexels[I] := C;
      Inc(I);
    end;
  SDL_UpdateTexture(FWall, nil, @FTexels[0], PCols * 4);
  Dst.x := 0; Dst.y := Bar; Dst.w := PCols * Patch; Dst.h := PRows * Patch;
  SDL_RenderTexture(Renderer, FWall, nil, @Dst);
  SDL_RenderTexture(Renderer, FBarriers, nil, @Dst);
end;

procedure TPlay.DrawField;
var
  I: Integer;
  X, Radius: Single;
begin
  FMap.Draw;
  DrawTracks;
  DrawPaint;
  DrawFence;
  for I := 0 to High(FItems) do
    if FItems[I].Kind = tlNoisemaker then Image('noisemaker').Draw(FItems[I].X - 16, FItems[I].Y - 16 + Bar)
    else if FItems[I].Kind = tlMilk then Image('milk', 20).Draw(FItems[I].X - 10, FItems[I].Y - 10 + Bar)
    else if FItems[I].Kind = tlBone then Image('bone', 20).Draw(FItems[I].X - 10, FItems[I].Y - 10 + Bar);
  for I := 0 to High(FLevel.Baits) do
    if FLevel.Baits[I].Kind = 'o' then Image('bone', 20).Draw(FLevel.Baits[I].X - 10, FLevel.Baits[I].Y - 10 + Bar)
    else Image('milk', 20).Draw(FLevel.Baits[I].X - 10, FLevel.Baits[I].Y - 10 + Bar);
  { a brush that is above the painter on screen goes underneath }
  if FDirY > 0 then DrawBrush;
  DrawSigns;
  FSprites.Draw;
  DrawStars;
  if FDirY <= 0 then DrawBrush;
  if FRing > 0 then
  begin
    Radius := NoiseRange * (1 - FRing / 0.4);
    FrameRect(FRingX - Radius, FRingY + Bar - Radius, 2 * Radius, 2 * Radius, $C0FFFFFF);
  end;
end;

{ a little yellow trestle with red stripes }
{ worn earth from each exit's path out to the grass }
procedure TPlay.DrawTracks;
var
  I: Integer;
  X, Y: Integer;
begin
  for I := 0 to High(FLevel.Gates) do
  begin
    X := FLevel.Gates[I].C * Cell;
    Y := FLevel.Gates[I].R * Cell + Bar;
    if (FLevel.Gates[I].R = FLevel.CourseT - 1) or (FLevel.Gates[I].R = FLevel.CourseB + 1) then
      FillRect(X + 3, Y, Cell - 6, Cell, $FF9C8458)
    else
      FillRect(X, Y + 3, Cell, Cell - 6, $FF9C8458);
  end;
end;

{ a low wall along the outer edge of the course, open where the exits are }
procedure TPlay.DrawFence;
const
  Wide = 4;
var
  L, T, R, B: Integer;

  function Gap(AX, AY: Integer): Boolean;   { a map pixel in the opening by some exit }
  var
    I, C0, R0: Integer;
  begin
    for I := 0 to High(FLevel.Gates) do
    begin
      C0 := FLevel.Gates[I].C * Cell;
      R0 := FLevel.Gates[I].R * Cell;
      if (AX >= C0) and (AX < C0 + Cell) and (AY >= R0) and (AY < R0 + Cell) then Exit(True);
    end;
    Result := False;
  end;

  { a two pixel length of wall with its top left at (AX, AY), lying flat or standing }
  procedure Piece(AX, AY: Integer; Flat: Boolean; At: Integer);
  var
    Post: Boolean;
  begin
    if Gap(AX, AY) then Exit;
    { a stone post every square, and either side of each opening }
    if Flat then Post := (At mod Cell < 4) or Gap(AX - 4, AY) or Gap(AX + 4, AY)
    else Post := (At mod Cell < 4) or Gap(AX, AY - 4) or Gap(AX, AY + 4);
    if Flat then
    begin
      FillRect(AX, AY + Bar, 2, Wide, $FF8A6848);
      FillRect(AX, AY + Bar, 2, 1, $FFC8A878);
      FillRect(AX, AY + Bar + Wide - 1, 2, 1, $FF4A3424);
    end
    else
    begin
      FillRect(AX, AY + Bar, Wide, 2, $FF8A6848);
      FillRect(AX, AY + Bar, 1, 2, $FFC8A878);
      FillRect(AX + Wide - 1, AY + Bar, 1, 2, $FF4A3424);
    end;
    if Post then
      if Flat then FillRect(AX, AY + Bar - 1, 2, Wide + 2, $FF5C4430)
      else FillRect(AX - 1, AY + Bar, Wide + 2, 2, $FF5C4430);
  end;

  procedure Side(Start, Stop, Across: Integer; Flat: Boolean);
  var
    P: Integer;
  begin
    P := Start;
    while P < Stop do
    begin
      if Flat then Piece(P, Across, True, P - Start) else Piece(Across, P, False, P - Start);
      Inc(P, 2);
    end;
  end;

begin
  if Length(FLevel.Gates) = 0 then Exit;
  L := FLevel.CourseL * Cell;
  T := FLevel.CourseT * Cell;
  R := (FLevel.CourseR + 1) * Cell;
  B := (FLevel.CourseB + 1) * Cell;
  Side(L - Wide, R + Wide, T - Wide, True);
  Side(L - Wide, R + Wide, B, True);
  Side(T, B, L - Wide, False);
  Side(T, B, R, False);
end;

{ a little yellow trestle with red stripes, standing at (X, Y); faded for an empty place }
procedure Trestle(X, Y: Single; Size: Integer; Faded: Boolean; Card: Boolean = False; Health: Single = 1);
var
  K, Sag: Integer;
  Wood, Rim, Board, Stripe: TColor;

  procedure Part(DX, DY, W, H: Integer; C: TColor);
  begin
    FillRect(X + DX * Size, Y + DY * Size, W * Size, H * Size, C);
  end;

  { the colour, gone thin with age }
  function Worn(C: TColor): TColor;
  begin
    Result := (C and $00FFFFFF) or (LongWord(110 + Round(145 * Max(0, Min(1, Health)))) shl 24);
  end;

begin
  if Faded then
  begin
    Wood := $50202030; Rim := $50202030; Board := $40202030; Stripe := $30202030;
  end
  else if Card then
  begin
    Wood := Worn($FF7A5C3C); Rim := Worn($FF4A3828); Board := Worn($FFC8A070); Stripe := Worn($FFA04838);
  end
  else
  begin
    Wood := $FF5C4030; Rim := $FF202030; Board := $FFF0C848; Stripe := $FFC84030;
  end;

  if Health <= 0.25 then
  begin
    { in bits: a leg down, the board in two halves; it winks as it goes }
    if Trunc(Health * 40) and 1 = 0 then Exit;
    Part(-9, 4, 8, 4, Rim);   Part(-8, 5, 6, 2, Board);
    Part(2, 2, 8, 4, Rim);    Part(3, 3, 6, 2, Board);
    Part(-2, 6, 7, 2, Wood);
    Exit;
  end;
  if Health <= 0.6 then Sag := 2 else Sag := 0;
  Part(-7 - Sag div 2, 0, 2, 7, Wood);
  Part(5 + Sag div 2, 0, 2, 7, Wood);
  if Sag = 0 then
  begin
    Part(-9, -7, 18, 9, Rim);
    Part(-8, -6, 16, 7, Board);
    for K := 0 to 2 do Part(-6 + K * 5, -6, 2, 7, Stripe);
  end
  else
  begin
    { one end has slipped }
    Part(-9, -7, 9, 9, Rim);       Part(0, -7 + Sag, 9, 9, Rim);
    Part(-8, -6, 8, 7, Board);     Part(0, -6 + Sag, 8, 7, Board);
    Part(-6, -6, 2, 7, Stripe);    Part(4, -6 + Sag, 2, 7, Stripe);
  end;
end;

procedure TPlay.DrawSigns;
var
  I: Integer;
begin
  for I := 0 to High(FLevel.Signs) do
    if FLevel.SignLife > 0 then
      Trestle(FLevel.Signs[I].X * Grain, FLevel.Signs[I].Y * Grain + Bar, 1, False, True,
        FLevel.Signs[I].Left / FLevel.SignLife)
    else
      Trestle(FLevel.Signs[I].X * Grain, FLevel.Signs[I].Y * Grain + Bar, 1, False);
  { the ones still in hand wait below the paths; a shadow marks each one that is out }
  for I := 0 to FLevel.SignCount - 1 do
    Trestle(ScreenW div 2 + (2 * I - (FLevel.SignCount - 1)) * 24, FTrayY, 2, I >= FSignsHeld, FLevel.SignLife > 0);
end;

{ stars round the head of a cat that ran into a sign.  What a cat means to do shows only in how
  it holds itself. }
procedure TPlay.DrawStars;
var
  I, K: Integer;
  Cat: TCat;
begin
  for I := 0 to FSprites.Count - 1 do
    if FSprites[I] is TCat then
    begin
      Cat := TCat(FSprites[I]);
      if Cat.Trapped then
        for K := 0 to 2 do
          DrawText(Cat.X - 3 + 11 * Cos(FClock * 6 + K * 2.1), Cat.Y + Bar - 18 + 4 * Sin(FClock * 6 + K * 2.1),
            '*', $FFFFF0A0);
    end;
end;

{ a filled circle, row by row }
procedure Disc(X, Y, Radius: Single; C: TColor);
var
  Row: Integer;
  Half: Single;
begin
  for Row := Floor(Y - Radius) to Ceil(Y + Radius) - 1 do
  begin
    Half := Sqr(Radius) - Sqr(Row + 0.5 - Y);
    if Half <= 0 then Continue;
    Half := Sqrt(Half);
    FillRect(Round(X - Half), Row, Round(X + Half) - Round(X - Half), 1, C);
  end;
end;

{ the handle from the painter's hands, and the head across the way walked }
procedure TPlay.DrawBrush;
var
  DX, DY, Len, X, Y, Half: Single;
  I, Steps: Integer;
begin
  Len := Hypot(FDirX, FDirY);
  DX := FDirX / Len;
  DY := FDirY / Len;
  X := FPainter.X - DX * TrailBehind;
  Y := FPainter.Y - DY * TrailBehind;
  { once dragged, it follows round the bends }
  if Hypot(FLevel.BrushDX, FLevel.BrushDY) > 0 then
  begin
    X := FLevel.BrushX;
    Y := FLevel.BrushY;
    Len := Hypot(FLevel.BrushDX, FLevel.BrushDY);
    DX := FLevel.BrushDX / Len;
    DY := FLevel.BrushDY / Len;
  end;
  Steps := Round(Hypot(X - FPainter.X, Y - FPainter.Y));
  for I := 3 to Steps - 2 do
    Disc(FPainter.X + (X - FPainter.X) * I / Steps, FPainter.Y + (Y - FPainter.Y) * I / Steps + Bar, 1.6, $FFAA7846);
  Y := Y + Bar;
  Half := FLevel.BrushWide / 2 - 3;
  for I := -Round(Half) to Round(Half) do Disc(X - DY * I + DX * 2, Y + DX * I + DY * 2, 3, $FFBEBEC8);
  for I := -Round(Half) to Round(Half) do Disc(X - DY * I - DX * 2, Y + DX * I - DY * 2, 3, StageColour[0]);
end;

function TPlay.Percent: Integer;
begin
  { rounded down, so 100 means every part }
  if FLevel.Guarding then Result := FLevel.PartsDry * 100 div FLevel.Parts
  else Result := FLevel.PartsPainted * 100 div FLevel.Parts;
end;

procedure TPlay.DrawStatus;
var
  Left: Single;
  I: Integer;
  C: TColor;
  Phase, Count: string;
begin
  FillRect(0, 0, ScreenW, Bar, $FF202030);
  DrawText(8, 4, FLevel.Name);
  DrawText(8, 22, 'LIVES ' + IntToStr(FLives), $FFA8ACB8);
  { the colours a coat goes through }
  DrawText(152, 4, 'wet', $FFA8ACB8);
  DrawText(208, 4, 'dry', $FFA8ACB8);
  for I := 0 to 3 do FillRect(152 + I * 20, 22, 18, 12, StageColour[I]);

  C := $FFFFFFFF;
  if FLevel.Guarding then C := $FF80D0FF
  else if (FTimeLeft < 8) and (Trunc(FClock * 4) and 1 = 0) then C := $FFF06050;
  { past the clock and waiting on the last wet bits, it counts those down }
  if FLevel.Guarding and (FTimeLeft <= 0) then Left := FLevel.WetFor else Left := FTimeLeft;
  DrawText(ScreenW div 2 - 24, 4, Format('%3d', [Ceil(Max(0, Left))]), C, 2);

  if FLevel.Guarding then
  begin
    Phase := 'GUARD';
    Count := 'DRY';
  end
  else
  begin
    Phase := 'PAINT';
    Count := 'DONE';
  end;
  DrawText(376, 4, Count);
  DrawText(376, 22, IntToStr(Percent) + '%', $FFF0C848);
  DrawText(448, 4, Phase, C);
  { no tool box on a level without a tool }
  if not FHasTools then Exit;
  DrawText(544, 12, 'TOOL', $FFA8ACB8);
  FrameRect(592, 3, 34, 34, $FFA8ACB8);
  if FTool = tlNoisemaker then Image('noisemaker').Draw(593, 4)
  else if FTool = tlMilk then Image('milk', 20).Draw(599, 10)
  else if FTool = tlBone then Image('bone', 20).Draw(599, 10);
  { greyed while it recharges, clearing from the top }
  if FCooldown > 0 then
    FillRect(593, 36 - Round(32 * FCooldown / FLevel.Recharge), 32, Round(32 * FCooldown / FLevel.Recharge), $C0202030);
end;

procedure TPlay.Message_(const Head, Line: string);
begin
  FillRect(80, ScreenH div 2 - 48, ScreenW - 160, 96, $E0181820);
  DrawTextCentered(ScreenH div 2 - 36, Head, $FFF0C848, 2);
  DrawTextCentered(ScreenH div 2 + 12, Line);
end;

procedure TPlay.Draw;
begin
  Clear($FF000000);
  CamX := 0;
  CamY := -Bar;
  DrawField;
  DrawStatus;
  case FState of
    stReady:
      if (FLevel.SignCount > 0) and (FLevel.SignLife > 0) then
        Message_('Level ' + IntToStr(FNumber), 'Paint it all, then guard it. X: cardboard sign, it will not last')
      else if FLevel.SignCount > 0 then
        Message_('Level ' + IntToStr(FNumber), 'Paint it all, then guard it. X: wet paint sign')
      else Message_('Level ' + IntToStr(FNumber), 'Paint it all, then guard it. No signs today');
    stInspect: Message_('ALL PAINTED', 'now keep it clean until it dries');
    stWon:
      if LevelText(FNumber + 1) <> '' then Message_('DRY!', 'on to the next wall')
      else Message_('ALL DRY!', 'that was the last level');
    stLost:
      if (FLives > 0) and FLevel.Guarding then Message_('NOT CLEAN', 'failed the inspection; try again')
      else if FLives > 0 then Message_('TIME UP', 'try again')
      else Message_('GAME OVER', 'fired');
  end;
end;

procedure TPlay.Suspend;
begin
  if FState = stPlaying then PushScene(TPauseScene.Create);
end;

end.
