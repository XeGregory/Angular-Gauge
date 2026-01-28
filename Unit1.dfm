object Form1: TForm1
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu]
  BorderStyle = bsSingle
  Caption = 'Angular Gauge GDI+'
  ClientHeight = 334
  ClientWidth = 350
  Color = clBtnFace
  DoubleBuffered = True
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poDesktopCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnResize = FormResize
  TextHeight = 15
  object PaintBox1: TPaintBox
    Left = 0
    Top = 0
    Width = 350
    Height = 280
    Align = alClient
    OnPaint = PaintBox1Paint
    ExplicitLeft = 56
    ExplicitTop = 48
    ExplicitWidth = 105
    ExplicitHeight = 105
  end
  object ButtonRandom: TButton
    AlignWithMargins = True
    Left = 3
    Top = 306
    Width = 344
    Height = 25
    Align = alBottom
    Caption = 'Progression al'#233'atoire'
    TabOrder = 0
    OnClick = ButtonRandomClick
  end
  object ColorScale: TCheckBox
    AlignWithMargins = True
    Left = 3
    Top = 283
    Width = 344
    Height = 17
    Align = alBottom
    Caption = #201'chelle de couleur'
    TabOrder = 1
  end
  object Timer1: TTimer
    OnTimer = Timer1Timer
    Left = 24
    Top = 16
  end
end
