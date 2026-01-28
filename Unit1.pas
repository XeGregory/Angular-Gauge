unit Unit1;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  Vcl.ExtCtrls, Vcl.StdCtrls, Winapi.GDIPAPI, Winapi.GDIPOBJ, System.Types;

type
  TForm1 = class(TForm)
    PaintBox1: TPaintBox;
    Timer1: TTimer;
    ButtonRandom: TButton;
    ColorScale: TCheckBox;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure PaintBox1Paint(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure ButtonRandomClick(Sender: TObject);
    procedure FormResize(Sender: TObject);
  private
    FGdiPlusToken: ULONG_PTR;
    FValue: Single;
    FTargetValue: Single;
    procedure DrawGauge(Graphics: TGPGraphics; const R: TRectF);
    function ValueToAngle(AValue: Single): Single;
  end;

var
  Form1: TForm1;

implementation

{$R *.dfm}

uses
  Math;

const
  GAUGE_ROTATION_DEG = -90.0;

function DegToRad(Deg: Single): Single;
begin
  Result := Deg * Pi / 180;
end;

function Lerp(a, b, t: Single): Single;
begin
  Result := a + (b - a) * t;
end;

function LerpColor(c1, c2: TGPColor; t: Single): TGPColor;
var
  a1, r1, g1, b1: Integer;
  a2, r2, g2, b2: Integer;
  aR, rR, gR, bR: Integer;
begin
  a1 := (c1 shr 24) and $FF;
  r1 := (c1 shr 16) and $FF;
  g1 := (c1 shr 8) and $FF;
  b1 := c1 and $FF;

  a2 := (c2 shr 24) and $FF;
  r2 := (c2 shr 16) and $FF;
  g2 := (c2 shr 8) and $FF;
  b2 := c2 and $FF;

  aR := Round(Lerp(a1, a2, t));
  rR := Round(Lerp(r1, r2, t));
  gR := Round(Lerp(g1, g2, t));
  bR := Round(Lerp(b1, b2, t));

  Result := MakeColor(aR, rR, gR, bR);
end;

function ValueToColor(AValue: Single): TGPColor;
const
  COL_GREEN: TGPColor = $FF00B400;
  COL_YELLOW: TGPColor = $FFF0DC00;
  COL_ORANGE: TGPColor = $FFFF8C00;
  COL_RED: TGPColor = $FFC81E1E;
var
  v: Single;
begin
  if AValue < 0 then
    AValue := 0;
  if AValue > 100 then
    AValue := 100;
  v := AValue / 100.0;

  if v <= 0.6 then
    Result := LerpColor(COL_GREEN, COL_YELLOW, v / 0.6)
  else if v <= 0.8 then
    Result := LerpColor(COL_YELLOW, COL_ORANGE, (v - 0.6) / 0.2)
  else
    Result := LerpColor(COL_ORANGE, COL_RED, (v - 0.8) / 0.2);
end;

{ TForm1 }

procedure TForm1.FormCreate(Sender: TObject);
var
  StartupInput: TGdiplusStartupInput;
  Status: TStatus;
begin
  // Initialisation GDI+
  StartupInput.GdiplusVersion := 1;
  StartupInput.DebugEventCallback := nil;
  StartupInput.SuppressBackgroundThread := False;
  StartupInput.SuppressExternalCodecs := False;
  FGdiPlusToken := 0;
  Status := GdiplusStartup(FGdiPlusToken, @StartupInput, nil);
  if Status <> Ok then
    raise Exception.CreateFmt('GDI+ initialization failed (code %d)',
      [Integer(Status)]);

  FValue := 0.0;
  FTargetValue := 0.0;

  Timer1.Interval := 16;
  Timer1.Enabled := True;

  PaintBox1.Align := alClient;
  PaintBox1.Invalidate;
end;

procedure TForm1.FormDestroy(Sender: TObject);
begin
  if FGdiPlusToken <> 0 then
    GdiplusShutdown(FGdiPlusToken);
end;

procedure TForm1.FormResize(Sender: TObject);
begin
  PaintBox1.Invalidate;
end;

procedure TForm1.PaintBox1Paint(Sender: TObject);
var
  g: TGPGraphics;
  rc: TRect;
  size, left, top: Integer;
  rf: TRectF;
  Margin: Integer;
begin
  rc := PaintBox1.ClientRect;
  g := TGPGraphics.Create(PaintBox1.Canvas.Handle);
  try
    g.SetSmoothingMode(SmoothingModeHighQuality);
    g.Clear(MakeColor(255, 255, 255, 255));

    Margin := 10;

    size := Min(rc.Width, rc.Height) - 2 * Margin;
    if size < 10 then
      size := 10;

    left := (rc.Width - size) div 2;
    top := (rc.Height - size) div 2;

    rf := RectF(left, top, left + size, top + size);

    DrawGauge(g, rf);
  finally
    g.Free;
  end;
end;

procedure TForm1.Timer1Timer(Sender: TObject);
const
  InterpFactor = 0.08;
begin
  if Abs(FValue - FTargetValue) > 0.001 then
  begin
    FValue := FValue + (FTargetValue - FValue) * InterpFactor;
    if Abs(FValue - FTargetValue) < 0.01 then
      FValue := FTargetValue;
    PaintBox1.Invalidate;
  end;
end;

procedure TForm1.ButtonRandomClick(Sender: TObject);
begin
  FTargetValue := Random * 100;
end;

function TForm1.ValueToAngle(AValue: Single): Single;
const
  BaseStart = -135.0;
  SweepAngle = 270.0;
begin
  if AValue < 0 then
    AValue := 0;
  if AValue > 100 then
    AValue := 100;
  Result := BaseStart + (AValue / 100.0) * SweepAngle + GAUGE_ROTATION_DEG;
end;

procedure TForm1.DrawGauge(Graphics: TGPGraphics; const R: TRectF);
var
  cx, cy, radius: Single;
  penBackground, penTicks, penNeedle, penSeg: TGPPen;
  brushLabel, brushCenter, brushValue: TGPSolidBrush;
  rectArc: TGPRectF;
  startAngle, SweepAngle: Single;
  i: Integer;
  tickAngle, tickRad: Single;
  x1, y1, x2, y2: Single;
  labelValue: string;
  fontSmall, fontValue: TGPFont;
  sf: TGPStringFormat;
  needleAngle, needleRad, needleX, needleY: Single;
  pt: TGPPointF;
  progressSweep: Single;
  segCount: Integer;
  segIndex: Integer;
  segStart, segSweep: Single;
  segMidValue: Single;
  segColor: TGPColor;
  halfOverlapFrac: Single;
  drawStart, drawSweep, overlap: Single;
begin
  cx := (R.left + R.Right) / 2;
  cy := (R.top + R.Bottom) / 2;
  radius := Min(R.Width, R.Height) / 2 - 10;

  rectArc.X := cx - radius;
  rectArc.Y := cy - radius;
  rectArc.Width := radius * 2;
  rectArc.Height := radius * 2;

  startAngle := -135.0 + GAUGE_ROTATION_DEG;
  SweepAngle := 270.0;

  penBackground := TGPPen.Create(MakeColor(255, 230, 230, 230), 18);
  penTicks := TGPPen.Create(MakeColor(255, 80, 80, 80), 2);
  penNeedle := TGPPen.Create(MakeColor(255, 200, 30, 30), 4);

  brushLabel := TGPSolidBrush.Create(MakeColor(255, 60, 60, 60));
  brushCenter := TGPSolidBrush.Create(MakeColor(255, 80, 80, 80));
  brushValue := TGPSolidBrush.Create(MakeColor(255, 30, 30, 30));

  fontSmall := TGPFont.Create('Segoe UI', 12, FontStyleRegular, UnitPixel);
  fontValue := TGPFont.Create('Segoe UI', 18, FontStyleBold, UnitPixel);
  sf := TGPStringFormat.Create;
  sf.SetAlignment(StringAlignmentCenter);
  sf.SetLineAlignment(StringAlignmentCenter);

  try
    penBackground.SetLineCap(LineCapRound, LineCapRound, DashCapFlat);
    Graphics.DrawArc(penBackground, rectArc, startAngle, SweepAngle);

    progressSweep := (FValue / 100.0) * SweepAngle;

    if Assigned(ColorScale) and ColorScale.Checked then
    begin
      segCount := 80;
      if segCount < 4 then
        segCount := 4;

      penSeg := TGPPen.Create(MakeColor(255, 0, 0, 0), 12);
      try
        penSeg.SetWidth(18);
        penSeg.SetLineCap(LineCapFlat, LineCapFlat, DashCapFlat);
        penSeg.SetLineJoin(LineJoinMiter);
        halfOverlapFrac := 0.12;

        for segIndex := 0 to segCount - 1 do
        begin
          segStart := startAngle + (segIndex / segCount) * progressSweep;
          segSweep := (1 / segCount) * progressSweep;
          if segSweep <= 0 then
            Break;

          overlap := segSweep * halfOverlapFrac;
          drawStart := segStart - overlap;
          drawSweep := segSweep + 2 * overlap;

          if drawStart < startAngle then
          begin
            drawSweep := drawSweep - (startAngle - drawStart);
            drawStart := startAngle;
          end;
          if (drawStart + drawSweep) > (startAngle + progressSweep) then
            drawSweep := (startAngle + progressSweep) - drawStart;

          if drawSweep <= 0 then
            Continue;

          segMidValue := ((segIndex + 0.5) / segCount) *
            (progressSweep / SweepAngle) * 100.0;
          segColor := ValueToColor(segMidValue);
          penSeg.SetColor(segColor);

          Graphics.DrawArc(penSeg, rectArc, drawStart, drawSweep);
        end;
      finally
        penSeg.Free;
      end;
    end
    else
    begin
      penBackground.SetColor(ValueToColor(FValue));
      penBackground.SetWidth(18);
      penBackground.SetLineCap(LineCapRound, LineCapRound, DashCapFlat);
      Graphics.DrawArc(penBackground, rectArc, startAngle, progressSweep);
    end;

    for i := 0 to 10 do
    begin
      tickAngle := startAngle + i * (SweepAngle / 10.0);
      tickRad := DegToRad(tickAngle);

      x1 := cx + Cos(tickRad) * (radius - 9);
      y1 := cy + Sin(tickRad) * (radius - 9);
      x2 := cx + Cos(tickRad) * (radius - 25);
      y2 := cy + Sin(tickRad) * (radius - 25);
      Graphics.DrawLine(penTicks, x1, y1, x2, y2);

      labelValue := IntToStr(Round(i * 10));
      pt.X := cx + Cos(tickRad) * (radius - 40);
      pt.Y := cy + Sin(tickRad) * (radius - 40);
      Graphics.DrawString(labelValue, -1, fontSmall, pt, sf, brushLabel);
    end;

    needleAngle := ValueToAngle(FValue);
    needleRad := DegToRad(needleAngle);
    needleX := cx + Cos(needleRad) * (radius - 50);
    needleY := cy + Sin(needleRad) * (radius - 50);

    penNeedle.SetLineCap(LineCapRound, LineCapRound, DashCapFlat);
    Graphics.DrawLine(penNeedle, cx, cy, needleX, needleY);

    Graphics.FillEllipse(brushCenter, cx - 6, cy - 6, 12, 12);

    pt.X := cx;
    pt.Y := cy + radius / 2.5;
    labelValue := FormatFloat('0.0', FValue) + ' %';
    Graphics.DrawString(labelValue, -1, fontValue, pt, sf, brushValue);

  finally
    penBackground.Free;
    penTicks.Free;
    penNeedle.Free;
    brushLabel.Free;
    brushCenter.Free;
    brushValue.Free;
    fontSmall.Free;
    fontValue.Free;
    sf.Free;
  end;
end;

end.
