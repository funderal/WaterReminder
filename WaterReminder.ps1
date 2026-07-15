<#
╔══════════════════════════════════════════════════════════════════╗
║              💧 饮水提示器 WaterReminder                         ║
║                                                                  ║
║  带可视化界面的智能饮水提醒工具                                   ║
║  · MIUI 风格界面 · 自定义设置 · 系统托盘后台运行                  ║
║  · 定时 Toast 通知 · 开机自启                                    ║
╚══════════════════════════════════════════════════════════════════╝
#>

# ============================================================
# 加载必要的程序集
# ============================================================
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ============================================================
# 全局变量
# ============================================================
$script:ConfigPath = Join-Path $PSScriptRoot "settings.json"
$script:Settings = $null
$script:NextNotifyTime = $null
$script:Timer = $null
$script:IsNotifying = $false
$script:TimerPopupWindow = $null
$script:TestPopupWindow = $null
$script:Window = $null
$script:NotifyIcon = $null
$script:UI = $null
$script:PopupGifElem = $null
$script:GifFrames = $null
$script:SoundPlayer = $null
$script:GifTimer = $null
$script:GifFrameIdx = 0
$script:TodayDate = (Get-Date).ToString("yyyy-MM-dd")
$script:HistoryPath = Join-Path $PSScriptRoot "history.json"
$script:ScriptPath = $MyInvocation.MyCommand.Path
if (-not (Test-Path $script:ScriptPath -ErrorAction SilentlyContinue)) {
    $script:ScriptPath = Join-Path $PSScriptRoot "WaterReminder.ps1"
}

# ============================================================
# ===== XAML 界面布局 (MIUI 风格) =====
# ============================================================
$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="饮水提示器" Width="420" Height="640"
        WindowStyle="None" AllowsTransparency="True"
        WindowStartupLocation="CenterScreen"
        Background="Transparent"
        ResizeMode="CanMinimize"
        Topmost="False">

    <Window.Resources>
        <!-- 🐱 哈基米猫猫配色系统 -->
        <Color x:Key="CatPrimary">#FF8C42</Color>
        <SolidColorBrush x:Key="OrangeBrush" Color="#FF8C42"/>
        <SolidColorBrush x:Key="OrangeGradientStart" Color="#FFB347"/>
        <SolidColorBrush x:Key="OrangeGradientEnd" Color="#FF6B35"/>
        <SolidColorBrush x:Key="OrangeLightBrush" Color="#FFF3E0"/>
        <SolidColorBrush x:Key="CatPink" Color="#FF8A80"/>
        <SolidColorBrush x:Key="AcrylicBg" Color="#FFF8F0"/>
        <SolidColorBrush x:Key="WhiteBrush" Color="#FFFFFF"/>
        <SolidColorBrush x:Key="CardBg" Color="#FFFFFF"/>
        <SolidColorBrush x:Key="TextPrimary" Color="#1A1A1A"/>
        <SolidColorBrush x:Key="TextSecondary" Color="#8A8A8A"/>
        <SolidColorBrush x:Key="TextTertiary" Color="#BDBDBD"/>
        <SolidColorBrush x:Key="BorderLight" Color="#F0F0F0"/>
        <SolidColorBrush x:Key="DividerColor" Color="#F5F5F5"/>
        <SolidColorBrush x:Key="SwitchOff" Color="#E0E0E0"/>
        <SolidColorBrush x:Key="ShadowColor" Color="#1A000000"/>

        <!-- 底部安全区渐变 -->
        <LinearGradientBrush x:Key="BottomFade" StartPoint="0,0" EndPoint="0,1">
            <GradientStop Color="#00FFFFFF" Offset="0"/>
            <GradientStop Color="#FFFFFFFF" Offset="0.35"/>
        </LinearGradientBrush>

        <!-- ===== MIUI 生命感主按钮 ===== -->
        <Style x:Key="PrimaryButton" TargetType="Button">
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="FontSize" Value="15"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Height" Value="48"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Grid>
                            <Border x:Name="gradientBg" CornerRadius="12"
                                    BorderThickness="0">
                                <Border.Background>
                                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                                        <GradientStop Color="#FFB347" Offset="0"/>
                                        <GradientStop Color="#FF8C42" Offset="0.5"/>
                                        <GradientStop Color="#FF6B35" Offset="1"/>
                                    </LinearGradientBrush>
                                </Border.Background>
                                <Border.Effect>
                                    <DropShadowEffect BlurRadius="12" Opacity="0.25"
                                                      ShadowDepth="2" Direction="270"/>
                                </Border.Effect>
                            </Border>
                            <Border CornerRadius="12" Background="Transparent"
                                    Name="overlay">
                                <ContentPresenter HorizontalAlignment="Center"
                                                  VerticalAlignment="Center"/>
                            </Border>
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="overlay" Property="Background" Value="#15FFFFFF"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="gradientBg" Property="Opacity" Value="0.85"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- ===== MIUI 生命感次要按钮 ===== -->
        <Style x:Key="SecondaryButton" TargetType="Button">
            <Setter Property="Foreground" Value="White"/>
            <Setter Property="FontSize" Value="15"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Height" Value="48"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Grid>
                            <Border x:Name="bg" CornerRadius="12"
                                    Background="#757575"
                                    BorderThickness="0">
                                <Border.Effect>
                                    <DropShadowEffect BlurRadius="8" Opacity="0.18"
                                                      ShadowDepth="1" Direction="270"/>
                                </Border.Effect>
                            </Border>
                            <Border CornerRadius="12" Background="Transparent"
                                    Name="overlay2">
                                <ContentPresenter HorizontalAlignment="Center"
                                                  VerticalAlignment="Center"/>
                            </Border>
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="overlay2" Property="Background" Value="#15FFFFFF"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="bg" Property="Opacity" Value="0.85"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- ===== MIUI 生命感填充分隔按钮（时间输入卡片） ===== -->
        <Style x:Key="TimeInputBox" TargetType="TextBox">
            <Setter Property="FontSize" Value="18"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="TextAlignment" Value="Center"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Foreground" Value="{StaticResource TextPrimary}"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Width" Value="50"/>
            <Setter Property="MaxLength" Value="2"/>
            <Setter Property="Padding" Value="0"/>
        </Style>

        <!-- ===== MIUI 生命感滑动开关 ===== -->
        <Style x:Key="ToggleSwitch" TargetType="ToggleButton">
            <Setter Property="Width" Value="50"/>
            <Setter Property="Height" Value="28"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ToggleButton">
                        <Border x:Name="Track" Width="50" Height="28"
                                CornerRadius="14" Background="#D1D1D6"
                                BorderThickness="0">
                            <Border x:Name="Thumb" Width="24" Height="24"
                                    CornerRadius="12" Background="White"
                                    HorizontalAlignment="Left"
                                    Margin="2,0,0,0">
                                <Border.Effect>
                                    <DropShadowEffect BlurRadius="6"
                                                      Opacity="0.25"
                                                      ShadowDepth="2"/>
                                </Border.Effect>
                            </Border>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsChecked" Value="True">
                                <Setter TargetName="Track" Property="Background" Value="#FF8C42"/>
                                <Setter TargetName="Thumb" Property="Margin" Value="24,0,0,0"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- ===== 选择框样式（MIUI 风格） ===== -->
        <Style x:Key="StyledComboBox" TargetType="ComboBox">
            <Setter Property="Height" Value="40"/>
            <Setter Property="FontSize" Value="14"/>
            <Setter Property="Foreground" Value="{StaticResource TextPrimary}"/>
            <Setter Property="BorderBrush" Value="{StaticResource BorderLight}"/>
            <Setter Property="Background" Value="{StaticResource WhiteBrush}"/>
            <Setter Property="Margin" Value="2,0"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="ComboBox">
                        <Border BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="8"
                                Background="{TemplateBinding Background}">
                            <Grid>
                                <ContentPresenter x:Name="ContentSite"
                                                  Margin="8,0,24,0"
                                                  VerticalAlignment="Center"
                                                  HorizontalAlignment="Left"/>
                                <TextBlock Text="▼" FontSize="8"
                                           Foreground="{StaticResource TextTertiary}"
                                           VerticalAlignment="Center" HorizontalAlignment="Right"
                                           Margin="0,0,8,0"/>
                            </Grid>
                        </Border>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <!-- ===== 卡片阴影效果 ===== -->
        <DropShadowEffect x:Key="CardShadow" BlurRadius="16" Opacity="0.07"
                          ShadowDepth="2" Direction="270" Color="#000000"/>
        <DropShadowEffect x:Key="CardShadowBottom" BlurRadius="12" Opacity="0.05"
                          ShadowDepth="-1" Direction="90" Color="#000000"/>
    </Window.Resources>

    <!-- ===== 主窗口 ===== -->
    <Grid>
        <!-- 磨砂背景层 -->
        <Border CornerRadius="18" Background="{StaticResource AcrylicBg}" Margin="10">
            <Border.Effect>
                <DropShadowEffect BlurRadius="36" Opacity="0.3" ShadowDepth="4" Direction="270"/>
            </Border.Effect>
        </Border>

        <!-- 内容容器 -->
        <Border CornerRadius="18" Background="{StaticResource AcrylicBg}" Margin="10">
            <Grid>
                <Grid.RowDefinitions>
                    <RowDefinition Height="64"/>
                    <RowDefinition Height="*"/>
                    <RowDefinition Height="88"/>
                </Grid.RowDefinitions>

                <!-- ====== MIUI 生命感顶部标题栏 ====== -->
                <Border Grid.Row="0" CornerRadius="18,18,0,0">
                    <Border.Background>
                        <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                            <GradientStop Color="#FFB347" Offset="0"/>
                            <GradientStop Color="#FF8C42" Offset="0.5"/>
                            <GradientStop Color="#FF6B35" Offset="1"/>
                        </LinearGradientBrush>
                    </Border.Background>
                    <Border.Effect>
                        <DropShadowEffect BlurRadius="16" Opacity="0.2"
                                          ShadowDepth="2" Direction="270"/>
                    </Border.Effect>
                    <Grid Margin="20,0">
                        <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                            <TextBlock Text="🐱" FontSize="22" Margin="0,0,8,0"
                                       VerticalAlignment="Center"/>
                            <StackPanel VerticalAlignment="Center">
                                <TextBlock Text="哈基米饮水提醒" Foreground="White"
                                           FontSize="18" FontWeight="SemiBold"
                                           VerticalAlignment="Bottom"/>
                                <TextBlock Text="哈～哈基米哈基米～" Foreground="#FFE0B2"
                                           FontSize="10" FontWeight="Normal"
                                           Opacity="0.85"
                                           Margin="0,-1,0,0"/>
                            </StackPanel>
                        </StackPanel>
                        <StackPanel Orientation="Horizontal"
                                    HorizontalAlignment="Right"
                                    VerticalAlignment="Center">
                            <Button x:Name="MinimizeBtn" Content="─"
                                    Foreground="White" Background="Transparent"
                                    BorderThickness="0" FontSize="18" Cursor="Hand"
                                    Width="40" Height="40"/>
                            <Button x:Name="CloseBtn" Content="✕"
                                    Foreground="White" Background="Transparent"
                                    BorderThickness="0" FontSize="15" Cursor="Hand"
                                    Width="40" Height="40"/>
                        </StackPanel>
                    </Grid>
                </Border>

                <!-- ====== 内容滚动区 ====== -->
                <ScrollViewer Grid.Row="1" BorderThickness="0"
                              VerticalScrollBarVisibility="Hidden"
                              Margin="0,0,0,0"
                              PanningMode="VerticalOnly">
                    <StackPanel Margin="16,16,16,0">

                        <!-- ===== 卡片 1: 提醒间隔（MIUI 生命感风格） ===== -->
                        <Border CornerRadius="14" Background="{StaticResource CardBg}"
                                Padding="20" Margin="0,0,0,14"
                                Effect="{StaticResource CardShadow}">
                            <StackPanel>
                                <StackPanel Orientation="Horizontal" Margin="0,0,0,16">
                                    <Border Background="#FFF3E0" CornerRadius="8" Width="32" Height="32"
                                            HorizontalAlignment="Left">
                                        <TextBlock Text="🐱" FontSize="15" HorizontalAlignment="Center"
                                                   VerticalAlignment="Center"/>
                                    </Border>
                                    <TextBlock Text="提醒间隔" FontSize="14" FontWeight="SemiBold"
                                               Foreground="{StaticResource TextPrimary}"
                                               Margin="10,0,0,0" VerticalAlignment="Center"/>
                                </StackPanel>
                                <Grid>
                                    <Grid.ColumnDefinitions>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="Auto"/>
                                        <ColumnDefinition Width="*"/>
                                        <ColumnDefinition Width="Auto"/>
                                        <ColumnDefinition Width="*"/>
                                    </Grid.ColumnDefinitions>
                                    <!-- 时 -->
                                    <Border Grid.Column="0"
                                            Background="#F8F8FA" CornerRadius="10"
                                            BorderThickness="0" Margin="0,0,4,0">
                                        <StackPanel HorizontalAlignment="Center" Margin="6,8">
                                            <TextBox x:Name="IntervalHours" Style="{StaticResource TimeInputBox}"/>
                                            <TextBlock Text="小时" FontSize="10" TextAlignment="Center"
                                                       Foreground="{StaticResource TextSecondary}" Margin="0,2,0,0"/>
                                        </StackPanel>
                                    </Border>
                                    <TextBlock Grid.Column="1" Text=":" FontSize="18"
                                               Foreground="{StaticResource TextTertiary}"
                                               VerticalAlignment="Center" Margin="4,0"/>
                                    <!-- 分 -->
                                    <Border Grid.Column="2"
                                            Background="#F8F8FA" CornerRadius="10"
                                            BorderThickness="0" Margin="0,0,4,0">
                                        <StackPanel HorizontalAlignment="Center" Margin="6,8">
                                            <TextBox x:Name="IntervalMinutes" Style="{StaticResource TimeInputBox}"/>
                                            <TextBlock Text="分钟" FontSize="10" TextAlignment="Center"
                                                       Foreground="{StaticResource TextSecondary}" Margin="0,2,0,0"/>
                                        </StackPanel>
                                    </Border>
                                    <TextBlock Grid.Column="3" Text=":" FontSize="18"
                                               Foreground="{StaticResource TextTertiary}"
                                               VerticalAlignment="Center" Margin="4,0"/>
                                    <!-- 秒 -->
                                    <Border Grid.Column="4"
                                            Background="#F8F8FA" CornerRadius="10"
                                            BorderThickness="0" Margin="0,0,0,0">
                                        <StackPanel HorizontalAlignment="Center" Margin="6,8">
                                            <TextBox x:Name="IntervalSeconds" Style="{StaticResource TimeInputBox}"/>
                                            <TextBlock Text="秒钟" FontSize="10" TextAlignment="Center"
                                                       Foreground="{StaticResource TextSecondary}" Margin="0,2,0,0"/>
                                        </StackPanel>
                                    </Border>
                                </Grid>

                                <!-- 倒计时分隔线 -->
                                <Border Height="1" Background="#F0F0F0" Margin="0,2,0,0"/>
                                <Border Background="#FFF3E0" CornerRadius="12" Padding="20,14" Margin="0,14,0,0">
                                    <StackPanel>
                                        <TextBlock Text="⏳ 距离下次饮水提示倒计时" FontSize="12"
                                                   Foreground="#BF8040"
                                                   HorizontalAlignment="Center" Margin="0,0,0,2"/>
                                        <TextBlock x:Name="CountdownText" Text="--:--:--"
                                                   FontSize="36" FontWeight="Bold"
                                                   HorizontalAlignment="Center"
                                                   Foreground="#FF8C42"
                                                   FontFamily="Consolas"/>
                                        <StackPanel Margin="0,10,0,0">
                                            <TextBlock Text="今日饮水" FontSize="10" Foreground="#BF8040" HorizontalAlignment="Center"/>
                                            <TextBlock x:Name="DrinkCountText" Text="0" FontSize="28" FontWeight="Bold" HorizontalAlignment="Center" Foreground="#FF8C42"/>
                                        </StackPanel>
                                        <Button x:Name="HistoryBtn" Content="📊 查看历史记录"
                                                FontSize="11" FontWeight="SemiBold"
                                                Height="32" Width="140"
                                                Margin="0,8,0,0"
                                                Cursor="Hand"
                                                Foreground="#FF8C42"
                                                Background="#FFFFFF"
                                                BorderThickness="1"
                                                BorderBrush="#FF8C42"/>
                                    </StackPanel>
                                </Border>
                            </StackPanel>
                        </Border>

                        <!-- ===== 卡片 2: 通知文案 ===== -->
                        <Border CornerRadius="14" Background="{StaticResource CardBg}"
                                Padding="20" Margin="0,0,0,14"
                                Effect="{StaticResource CardShadow}">
                            <StackPanel>
                                <StackPanel Orientation="Horizontal" Margin="0,0,0,16">
                                    <Border Background="#FFF3E0" CornerRadius="8" Width="32" Height="32">
                                        <TextBlock Text="🎵" FontSize="15" HorizontalAlignment="Center"
                                                   VerticalAlignment="Center"/>
                                    </Border>
                                    <TextBlock Text="通知文案" FontSize="14" FontWeight="SemiBold"
                                               Foreground="{StaticResource TextPrimary}"
                                               Margin="10,0,0,0" VerticalAlignment="Center"/>
                                </StackPanel>
                                <StackPanel>
                                    <TextBlock Text="标题" FontSize="12" Foreground="{StaticResource TextSecondary}"
                                               Margin="0,0,0,8"/>
                                    <Border Background="#F8F8FA" CornerRadius="10" BorderThickness="0">
                                        <TextBox x:Name="NotifyTitle" FontSize="14" Height="38"
                                                 Padding="12,0" BorderThickness="0"
                                                 Foreground="{StaticResource TextPrimary}"
                                                 Background="Transparent"/>
                                    </Border>
                                    <TextBlock Text="内容" FontSize="12" Foreground="{StaticResource TextSecondary}"
                                               Margin="0,14,0,8"/>
                                    <Border Background="#F8F8FA" CornerRadius="10" BorderThickness="0">
                                        <TextBox x:Name="NotifyMessage" FontSize="14" Height="38"
                                                 Padding="12,0" BorderThickness="0"
                                                 Foreground="{StaticResource TextPrimary}"
                                                 Background="Transparent"/>
                                    </Border>
                                </StackPanel>
                            </StackPanel>
                        </Border>

                        <!-- ===== 卡片 4: 开机自启 ===== -->
                        <Border CornerRadius="14" Background="{StaticResource CardBg}"
                                Padding="20" Margin="0,0,0,14"
                                Effect="{StaticResource CardShadow}">
                            <Grid>
                                <Grid.ColumnDefinitions>
                                    <ColumnDefinition Width="*"/>
                                    <ColumnDefinition Width="Auto"/>
                                </Grid.ColumnDefinitions>
                                <StackPanel Grid.Column="0" VerticalAlignment="Center">
                                    <StackPanel Orientation="Horizontal">
                                        <Border Background="#FFF3E0" CornerRadius="8" Width="32" Height="32">
                                            <TextBlock Text="🔥" FontSize="15" HorizontalAlignment="Center"
                                                       VerticalAlignment="Center"/>
                                        </Border>
                                        <TextBlock Text="开机自动运行" FontSize="14" FontWeight="SemiBold"
                                                   Foreground="{StaticResource TextPrimary}"
                                                   Margin="10,0,0,0" VerticalAlignment="Center"/>
                                    </StackPanel>
                                    <TextBlock Text="开机后自动在后台运行饮水提醒" FontSize="12"
                                               Foreground="{StaticResource TextSecondary}"
                                               Margin="42,4,0,0"/>
                                </StackPanel>
                                <ToggleButton x:Name="AutoStartToggle" Grid.Column="1"
                                              Style="{StaticResource ToggleSwitch}"
                                              VerticalAlignment="Center" IsChecked="False"/>
                            </Grid>
                        </Border>

                        <Rectangle Height="12" Fill="Transparent"/>
                    </StackPanel>
                </ScrollViewer>

                <!-- ====== 底部按钮栏 ====== -->
                <Border Grid.Row="2" CornerRadius="0,0,18,18"
                        Background="{StaticResource WhiteBrush}"
                        Padding="20,0,20,20">
                    <Border.Effect>
                        <DropShadowEffect BlurRadius="8" Opacity="0.04"
                                          ShadowDepth="-2" Direction="90"/>
                    </Border.Effect>
                    <Grid VerticalAlignment="Center">
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="*"/>
                            <ColumnDefinition Width="14"/>
                            <ColumnDefinition Width="*"/>
                        </Grid.ColumnDefinitions>
                        <Button x:Name="SaveBtn" Grid.Column="0"
                                Content="🐱 保存设置"
                                Style="{StaticResource PrimaryButton}"/>
                        <Button x:Name="TestBtn" Grid.Column="2"
                                Content="测试提醒 🐾"
                                Style="{StaticResource SecondaryButton}"/>
                    </Grid>
                </Border>
            </Grid>
        </Border>
    </Grid>
</Window>
'@

# ============================================================
# ===== 函数定义 =====
# ============================================================

# ---------- 创建并初始化窗口 ----------
function New-Window {
    $script:Window = [Windows.Markup.XamlReader]::Parse($xaml)

    # 获取所有 UI 元素引用
    $ui = @{}
    $names = @("IntervalHours","IntervalMinutes","IntervalSeconds",
               "NotifyTitle","NotifyMessage",
               "AutoStartToggle",
               "CountdownText",
               "DrinkCountText",
               "HistoryBtn",
               "SaveBtn","TestBtn","CloseBtn","MinimizeBtn")
    foreach ($name in $names) {
        $ui[$name] = $Window.FindName($name)
    }

    # 加载设置到界面
    Apply-SettingsToUI -ui $ui

    # 时/分/秒输入框实时限制最大 59
    $script:MaxInputGuard = $false
    $ui["IntervalHours"].Add_TextChanged({
        if ($script:MaxInputGuard) { return }
        $val = [int](($ui["IntervalHours"].Text) -replace '\D','')
        if ($val -gt 59) { $script:MaxInputGuard = $true; $ui["IntervalHours"].Text = "59"; $script:MaxInputGuard = $false }
    })
    $ui["IntervalMinutes"].Add_TextChanged({
        if ($script:MaxInputGuard) { return }
        $val = [int](($ui["IntervalMinutes"].Text) -replace '\D','')
        if ($val -gt 59) { $script:MaxInputGuard = $true; $ui["IntervalMinutes"].Text = "59"; $script:MaxInputGuard = $false }
    })
    $ui["IntervalSeconds"].Add_TextChanged({
        if ($script:MaxInputGuard) { return }
        $val = [int](($ui["IntervalSeconds"].Text) -replace '\D','')
        if ($val -gt 59) { $script:MaxInputGuard = $true; $ui["IntervalSeconds"].Text = "59"; $script:MaxInputGuard = $false }
    })

    # 时/分/秒输入框实时限制最大 59
    $ui["IntervalHours"].Add_TextChanged({
        $val = [int](($ui["IntervalHours"].Text) -replace '\D','')
        if ($val -gt 59) { $ui["IntervalHours"].Text = "59"; $ui["IntervalHours"].Select(2,0) }
    })
    $ui["IntervalMinutes"].Add_TextChanged({
        $val = [int](($ui["IntervalMinutes"].Text) -replace '\D','')
        if ($val -gt 59) { $ui["IntervalMinutes"].Text = "59"; $ui["IntervalMinutes"].Select(2,0) }
    })
    $ui["IntervalSeconds"].Add_TextChanged({
        $val = [int](($ui["IntervalSeconds"].Text) -replace '\D','')
        if ($val -gt 59) { $ui["IntervalSeconds"].Text = "59"; $ui["IntervalSeconds"].Select(2,0) }
    })

    # ---- 事件绑定 ----

    # 标题栏拖动
    $Window.Add_MouseLeftButtonDown({
        param($s, $e)
        try { $Window.DragMove() } catch {}
    })

    # 最小化 → 隐藏到托盘
    $ui["MinimizeBtn"].Add_Click({
        $Window.Hide()
        Show-TrayIcon
    })

    # 关闭 → 隐藏到托盘（不是退出）
    $ui["CloseBtn"].Add_Click({
        $Window.Hide()
        Show-TrayIcon
    })

    # 窗口关闭事件（右上角系统菜单等）
    $Window.Add_Closing({
        param($sender, $e)
        $e.Cancel = $true
        $Window.Hide()
        Show-TrayIcon
    })

    # 保存设置
    $ui["SaveBtn"].Add_Click({
        Save-Settings -FromUI $ui
    })

    # 测试提醒
    $ui["TestBtn"].Add_Click({
        Show-ReminderPopup -IsFromTimer $false -Title $ui["NotifyTitle"].Text -Message $ui["NotifyMessage"].Text
    })

    # 查看历史记录
    $ui["HistoryBtn"].Add_Click({
        Show-HistoryPopup
    })

    # 监听其他实例发来的显示窗口信号
    try {
        $script:AppSignal = New-Object System.Threading.EventWaitHandle($false, [System.Threading.EventResetMode]::AutoReset, $script:SignalEventName)
        $signalTimer = New-Object System.Windows.Threading.DispatcherTimer
        $signalTimer.Interval = New-Object System.TimeSpan(0, 0, 1)
        $signalTimer.Add_Tick({
            if ($script:AppSignal -and $script:AppSignal.WaitOne(0)) {
                Show-MainWindow
            }
        })
        $signalTimer.Start()
    }
    catch { }

    $script:UI = $ui
    return $ui
}

# ---------- 将设置应用到界面 ----------
function Apply-SettingsToUI {
    param($ui)

    # 间隔（时/分/秒）— 各字段最大 59
    $totalSec = [int]$script:Settings.IntervalSeconds
    $ui["IntervalHours"].Text = [math]::Min(59, [int]($totalSec / 3600))
    $ui["IntervalMinutes"].Text = [math]::Min(59, [int](($totalSec % 3600) / 60))
    $ui["IntervalSeconds"].Text = [math]::Min(59, $totalSec % 60)

    # 文案
    $ui["NotifyTitle"].Text = $script:Settings.NotifyTitle
    $ui["NotifyMessage"].Text = $script:Settings.NotifyMessage

    # 开机自启
    $ui["AutoStartToggle"].IsChecked = [bool]$script:Settings.AutoStart

    # 今日饮水计数
    $ui["DrinkCountText"].Text = [string][int]$script:Settings.DrinkCount
}

# ---------- 加载设置 ----------
function Load-Settings {
    if (Test-Path $script:ConfigPath) {
        try {
            $json = Get-Content $script:ConfigPath -Raw -Encoding UTF8
            $loaded = $json | ConvertFrom-Json
            # 兼容旧版配置：将 IntervalMinutes 转换为 IntervalSeconds
            # 同时确保所有字段都存在
            $script:Settings = [PSCustomObject]@{
                IntervalSeconds = if ($loaded.IntervalSeconds -ne $null) { [int]$loaded.IntervalSeconds }
                                  elseif ($loaded.IntervalMinutes -ne $null) { [int]$loaded.IntervalMinutes * 60 }
                                  else { 3600 }
                NotifyTitle = if ($loaded.NotifyTitle -ne $null) { "$($loaded.NotifyTitle)" } else { "🐱 哈基米叫你喝水！" }
                NotifyMessage = if ($loaded.NotifyMessage -ne $null) { "$($loaded.NotifyMessage)" } else { "哈～哈基米～哈基米～ 🎵`n南北绿豆！邪恶小臂嘎！💪" }
                AutoStart = if ($loaded.AutoStart -ne $null) { [bool]$loaded.AutoStart } else { $false }
                DrinkCount = if ($loaded.DrinkCount -ne $null -and $loaded.DrinkDate -eq $script:TodayDate) { [int]$loaded.DrinkCount } else { 0 }
                DrinkDate = $script:TodayDate
            }
        }
        catch {
            $script:Settings = $null
        }
    }

    if (-not $script:Settings) {
        $script:Settings = [PSCustomObject]@{
            IntervalSeconds = 3600
            NotifyTitle = "🐱 哈基米叫你喝水！"
            NotifyMessage = "哈～哈基米～哈基米～ 🎵`n南北绿豆！邪恶小臂嘎！💪"
            AutoStart = $false
            DrinkCount = 0
            DrinkDate = $script:TodayDate
        }
    }
}

# ---------- 保存设置 ----------
function Save-Settings {
    param($FromUI)

    # 收集间隔（时/分/秒）— 安全转换，空字符串视为 0，最大 59
    $h = [math]::Min(59, [math]::Max(0, [int](($FromUI["IntervalHours"].Text) -replace '\D','0')))
    $m = [math]::Min(59, [math]::Max(0, [int](($FromUI["IntervalMinutes"].Text) -replace '\D','0')))
    $s = [math]::Min(59, [math]::Max(0, [int](($FromUI["IntervalSeconds"].Text) -replace '\D','0')))
    $script:Settings.IntervalSeconds = ($h * 3600) + ($m * 60) + $s
    if ($script:Settings.IntervalSeconds -lt 1) { $script:Settings.IntervalSeconds = 1 }

    # 收集文案
    $script:Settings.NotifyTitle = $FromUI["NotifyTitle"].Text
    $script:Settings.NotifyMessage = $FromUI["NotifyMessage"].Text

    # 收集开机自启
    $script:Settings.AutoStart = if ($FromUI["AutoStartToggle"].IsChecked) { $true } else { $false }

    # 写入文件（UTF-8 BOM）
    $json = $script:Settings | ConvertTo-Json -Compress
    [System.IO.File]::WriteAllText($script:ConfigPath, $json, [System.Text.UTF8Encoding]::new($true))

    # 处理开机自启
    if ($script:Settings.AutoStart) {
        Register-AutoStart
    }
    else {
        Unregister-AutoStart
    }

    # 重启后台定时器
    Start-ReminderTimer

    # 托盘提示保存成功
    Show-TrayIcon -ShowBalloonTitle "✅ 保存成功" -ShowBalloonText "设置已保存，饮水提醒已更新"
}

# ---------- 系统托盘 ----------
function Show-TrayIcon {
    param(
        [string]$ShowBalloonTitle = "",
        [string]$ShowBalloonText = ""
    )

    if (-not $script:NotifyIcon) {
        # 加载图标文件
        $icoPath = Join-Path $PSScriptRoot "WaterReminder.ico"
        if (Test-Path $icoPath) {
            $icon = New-Object System.Drawing.Icon $icoPath
        }
        else {
            # 备选：绘制内建图标
            $bmp = New-Object System.Drawing.Bitmap 16, 16
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
            $g.Clear([System.Drawing.Color]::FromArgb(255, 30, 136, 229))
            $g.FillEllipse([System.Drawing.SolidBrush]::new([System.Drawing.Color]::White), 3, 3, 10, 10)
            $g.Dispose()
            $icon = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
            $bmp.Dispose()
        }

        $script:NotifyIcon = New-Object System.Windows.Forms.NotifyIcon
        $script:NotifyIcon.Icon = $icon
        $script:NotifyIcon.Text = "饮水提示器"
        $script:NotifyIcon.Visible = $true

        # 双击显示窗口
        $script:NotifyIcon.Add_MouseDoubleClick({
            Show-MainWindow
        })

        # 右键菜单
        $menu = New-Object System.Windows.Forms.ContextMenuStrip

        $showItem = New-Object System.Windows.Forms.ToolStripMenuItem
        $showItem.Text = "显示主窗口"
        $showItem.Add_Click({ Show-MainWindow })
        $menu.Items.Add($showItem) | Out-Null

        $menu.Items.Add("-") | Out-Null

        $testItem = New-Object System.Windows.Forms.ToolStripMenuItem
        $testItem.Text = "🔔 测试提醒"
        $testItem.Add_Click({
            Show-ReminderPopup -IsFromTimer $false -Title $script:Settings.NotifyTitle -Message $script:Settings.NotifyMessage
        })
        $menu.Items.Add($testItem) | Out-Null

        $menu.Items.Add("-") | Out-Null

        $exitItem = New-Object System.Windows.Forms.ToolStripMenuItem
        $exitItem.Text = "退出程序"
        $exitItem.Add_Click({ Exit-Application })
        $menu.Items.Add($exitItem) | Out-Null

        $script:NotifyIcon.ContextMenuStrip = $menu
    }

    $script:NotifyIcon.Visible = $true

    if ($ShowBalloonTitle -and $ShowBalloonText) {
        $script:NotifyIcon.BalloonTipTitle = $ShowBalloonTitle
        $script:NotifyIcon.BalloonTipText = $ShowBalloonText
        $script:NotifyIcon.ShowBalloonTip(3000)
    }
}

function Show-MainWindow {
    if ($script:Window) {
        $script:Window.WindowState = [System.Windows.WindowState]::Normal
        $script:Window.Show()
        $script:Window.Activate()
        $script:Window.Topmost = $true
        Start-Sleep -Milliseconds 100
        $script:Window.Topmost = $false
    }
    if ($script:NotifyIcon) {
        $script:NotifyIcon.Visible = $false
    }
}

# ---------- 更新历史饮水记录 ----------
function Update-History {
    $history = @{}
    if (Test-Path $script:HistoryPath) {
        try {
            $json = Get-Content $script:HistoryPath -Raw -Encoding UTF8
            if ($json) { $history = $json | ConvertFrom-Json }
        } catch { }
    }
    $today = (Get-Date).ToString("yyyy-MM-dd")
    $count = [int]$script:Settings.DrinkCount
    if ($history -is [PSCustomObject]) {
        Add-Member -InputObject $history -MemberType NoteProperty -Name $today -Value $count -Force
    } else {
        $history = [PSCustomObject]@{}
        Add-Member -InputObject $history -MemberType NoteProperty -Name $today -Value $count
    }
    $history | ConvertTo-Json -Compress | Out-File $script:HistoryPath -Encoding UTF8
}

# ---------- 显示历史记录弹窗 ----------
function Show-HistoryPopup {
    $hisPath = $script:HistoryPath
    $items = @()
    if (Test-Path $hisPath) {
        try {
            $json = Get-Content $hisPath -Raw -Encoding UTF8
            if ($json) {
                $h = $json | ConvertFrom-Json
                $today = (Get-Date).ToString("yyyy-MM-dd")
                foreach ($prop in $h.PSObject.Properties) {
                    $items += [PSCustomObject]@{ Date = $prop.Name; Count = $prop.Value }
                }
                $items = $items | Sort-Object Date -Descending
            }
        } catch { }
    }
    $hasData = ($items.Count -gt 0)

    $hisXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="" Width="360" Height="420"
        WindowStyle="None" AllowsTransparency="True"
        WindowStartupLocation="CenterScreen"
        Background="Transparent" Topmost="True"
        ShowInTaskbar="False" ShowActivated="False"
        ResizeMode="NoResize">
    <Border CornerRadius="18" Background="White" Margin="12">
        <Border.Effect>
            <DropShadowEffect BlurRadius="36" Opacity="0.35" ShadowDepth="4"/>
        </Border.Effect>
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="56"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="56"/>
            </Grid.RowDefinitions>
            <Border Grid.Row="0" CornerRadius="18,18,0,0">
                <Border.Background>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                        <GradientStop Color="#FFB347" Offset="0"/>
                        <GradientStop Color="#FF8C42" Offset="0.5"/>
                        <GradientStop Color="#FF6B35" Offset="1"/>
                    </LinearGradientBrush>
                </Border.Background>
                <Grid Margin="16,0">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <TextBlock Text="📊" FontSize="20" Margin="0,0,8,0" VerticalAlignment="Center"/>
                        <TextBlock Text="饮水历史记录" Foreground="White" FontSize="16" FontWeight="SemiBold" VerticalAlignment="Center"/>
                    </StackPanel>
                </Grid>
            </Border>
            <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="12,8">
                <StackPanel x:Name="HistoryListPanel"/>
            </ScrollViewer>
            <Border Grid.Row="2" CornerRadius="0,0,18,18" Padding="12,0,12,12" Background="White">
                <Border CornerRadius="10" Background="#FFF3E0" Margin="80,0">
                    <Button x:Name="HisCloseBtn" Content="关闭" FontSize="14" FontWeight="SemiBold"
                            Height="40" Cursor="Hand" BorderThickness="0"
                            Background="Transparent" Foreground="#FF8C42"/>
                </Border>
            </Border>
        </Grid>
    </Border>
</Window>
'@

    try {
        $hisWin = [Windows.Markup.XamlReader]::Parse($hisXaml)
        $panel = $hisWin.FindName("HistoryListPanel")
        $closeBtn = $hisWin.FindName("HisCloseBtn")

        # 关闭按钮
        $closeBtn.Add_Click({ $hisWin.Close() })
        $hisWin.Add_MouseLeftButtonDown({ $hisWin.DragMove() })

        # 填充数据
        if ($hasData) {
            $today = (Get-Date).ToString("yyyy-MM-dd")
            foreach ($item in $items) {
                $isToday = ($item.Date -eq $today)
                $bg = if ($isToday) { "#FFF3E0" } else { "#F8F8FA" }
                $tc = if ($isToday) { "#FF8C42" } else { "#1A1A1A" }
                $b = New-Object System.Windows.Controls.Border
                $b.Margin = "0,0,0,6"
                $b.CornerRadius = "8"
                $b.Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString($bg)
                $b.Padding = "12,10"
                $g = New-Object System.Windows.Controls.Grid
                $g.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
                $g.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
                $g.ColumnDefinitions[1].Width = "Auto"
                $d = New-Object System.Windows.Controls.TextBlock
                $d.Text = $item.Date
                $d.FontSize = 13
                $d.FontWeight = "Bold"
                $d.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString($tc)
                $d.VerticalAlignment = "Center"
                [System.Windows.Controls.Grid]::SetColumn($d, 0); $g.Children.Add($d)
                $c = New-Object System.Windows.Controls.TextBlock
                $c.Text = "🐱 $($item.Count) 次"
                $c.FontSize = 14
                $c.FontWeight = "Bold"
                $c.Foreground = "#FF8C42"
                $c.HorizontalAlignment = "Right"
                $c.VerticalAlignment = "Center"
                [System.Windows.Controls.Grid]::SetColumn($c, 1); $g.Children.Add($c)
                $b.Child = $g; $panel.Children.Add($b)
            }
        } else {
            $t = New-Object System.Windows.Controls.TextBlock
            $t.Text = "暂无饮水记录 🐱"
            $t.FontSize = 16
            $t.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#8A8A8A")
            $t.HorizontalAlignment = "Center"
            $t.Margin = "0,40,0,0"
            $panel.Children.Add($t)
        }
        $hisWin.ShowDialog() | Out-Null
    }
    catch { }
}

function Exit-Application {
    # 退出前保存历史记录
    Update-History
    # 退出前自动保存当前设置
    if ($script:UI) {
        $h = [math]::Max(0, [int]($script:UI["IntervalHours"].Text -replace '\D','0'))
        $m = [math]::Max(0, [int]($script:UI["IntervalMinutes"].Text -replace '\D','0'))
        $s = [math]::Max(0, [int]($script:UI["IntervalSeconds"].Text -replace '\D','0'))
        $script:Settings.IntervalSeconds = [math]::Max(1, ($h * 3600) + ($m * 60) + $s)
        $script:Settings.NotifyTitle = $script:UI["NotifyTitle"].Text
        $script:Settings.NotifyMessage = $script:UI["NotifyMessage"].Text
        $script:Settings.AutoStart = if ($script:UI["AutoStartToggle"].IsChecked) { $true } else { $false }
        $script:Settings.DrinkDate = (Get-Date).ToString("yyyy-MM-dd")
        $json = $script:Settings | ConvertTo-Json -Compress
        [System.IO.File]::WriteAllText($script:ConfigPath, $json, [System.Text.UTF8Encoding]::new($true))
    }
    if ($script:NotifyIcon) {
        $script:NotifyIcon.Visible = $false
        $script:NotifyIcon.Dispose()
    }
    if ($script:Timer) {
        $script:Timer.Stop()
        $script:Timer = $null
    }
    if ($script:GifTimer) {
        $script:GifTimer.Stop()
        $script:GifTimer = $null
    }
    if ($script:SoundPlayer) {
        try { $script:SoundPlayer.controls.stop(); $script:SoundPlayer.close() } catch { }
        $script:SoundPlayer = $null
    }
    if ($script:TimerPopupWindow) { try { $script:TimerPopupWindow.Close() } catch { } }
    if ($script:TestPopupWindow) { try { $script:TestPopupWindow.Close() } catch { } }
    if ($script:AppSignal) { try { $script:AppSignal.Dispose() } catch { } $script:AppSignal = $null }
    if ($script:AppMutex) { try { $script:AppMutex.ReleaseMutex(); $script:AppMutex.Dispose() } catch { } }
    [Environment]::Exit(0)
}

# ---------- MIUI 风格饮水提醒弹窗 ----------
function Show-ReminderPopup {
    param(
        [bool]$IsFromTimer = $true,
        [string]$Title,
        [string]$Message
    )

    $popupVar = if ($IsFromTimer) { "TimerPopupWindow" } else { "TestPopupWindow" }
    $existingPopup = $script.$popupVar
    if ($existingPopup -and $existingPopup.IsVisible) { return }

    $popupXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="" Width="440" Height="560"
        WindowStyle="None" AllowsTransparency="True"
        WindowStartupLocation="Manual"
        Background="Transparent"
        Topmost="False"
        ShowInTaskbar="False"
        ShowActivated="False"
        ResizeMode="NoResize">

    <Window.Resources>
        <SolidColorBrush x:Key="TextPrimary" Color="#1A1A1A"/>
        <SolidColorBrush x:Key="TextSecondary" Color="#8A8A8A"/>

        <Style x:Key="PopupBtn" TargetType="Button">
            <Setter Property="FontSize" Value="14"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Height" Value="44"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="border" Background="{TemplateBinding Background}"
                                CornerRadius="12">
                            <ContentPresenter HorizontalAlignment="Center"
                                              VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="border" Property="Opacity" Value="0.85"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Border CornerRadius="18" Background="White" Margin="12">
        <Border.Effect>
            <DropShadowEffect BlurRadius="36" Opacity="0.35" ShadowDepth="4"/>
        </Border.Effect>
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="60"/>
                <RowDefinition Height="300"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="64"/>
            </Grid.RowDefinitions>

            <!-- ====== 顶部橙色标题栏 ====== -->
            <Border Grid.Row="0" CornerRadius="18,18,0,0">
                <Border.Background>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                        <GradientStop Color="#FFB347" Offset="0"/>
                        <GradientStop Color="#FF8C42" Offset="0.5"/>
                        <GradientStop Color="#FF6B35" Offset="1"/>
                    </LinearGradientBrush>
                </Border.Background>
                <Grid Margin="20,0">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <TextBlock Text="🐱" FontSize="22" Margin="0,0,10,0" VerticalAlignment="Center"/>
                        <StackPanel VerticalAlignment="Center">
                            <TextBlock x:Name="PopupTitle" Text="喝水时间到！" Foreground="White" FontSize="18" FontWeight="SemiBold" VerticalAlignment="Bottom"/>
                            <TextBlock Text="哈～哈基米哈基米～" Foreground="#FFE0B2" FontSize="10" Opacity="0.85" Margin="0,-1,0,0"/>
                        </StackPanel>
                    </StackPanel>
                </Grid>
            </Border>

            <!-- ====== GIF 动图展示区 ====== -->
            <Border Grid.Row="1" ClipToBounds="True" Background="#FFF8F0">
                <Grid>
                    <Image x:Name="PopupGifBg" Stretch="Uniform" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                </Grid>
            </Border>

            <!-- ====== 消息文字区（纯白背景） ====== -->
            <StackPanel Grid.Row="2" HorizontalAlignment="Center" VerticalAlignment="Center" Margin="32,16">
                <TextBlock x:Name="PopupTitleCenter" Text="喝水时间到！" FontSize="18" FontWeight="SemiBold" Foreground="#1A1A1A" TextAlignment="Center" TextWrapping="Wrap" Margin="0,0,0,12"/>
                <TextBlock x:Name="PopupMessage" Text="该喝水啦，起来活动一下吧" FontSize="15" Foreground="#1A1A1A" TextAlignment="Center" TextWrapping="Wrap" Margin="0,0,0,8"/>
                <TextBlock x:Name="PopupSlogan" Text="哈基米叫你喝水啦 🐱🎵" FontSize="12" Foreground="#8A8A8A" TextAlignment="Center"/>
            </StackPanel>

            <!-- ====== 底部按钮 ====== -->
            <Border Grid.Row="3" CornerRadius="0,0,18,18" Padding="16,0,16,16" Background="White">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="10"/>
                        <ColumnDefinition Width="*"/>
                    </Grid.ColumnDefinitions>
                    <Button x:Name="PopupSnooze" Grid.Column="0" Content="稍后提醒" Background="#F5F5F5" Foreground="#666666" Style="{StaticResource PopupBtn}"/>
                    <Button x:Name="PopupDrank" Grid.Column="2" Content="已喝水 🐱" Background="#FF8C42" Foreground="White" Style="{StaticResource PopupBtn}"/>
                </Grid>
            </Border>
        </Grid>
    </Border>
</Window>
'@

    try {
        $popupWin = [Windows.Markup.XamlReader]::Parse($popupXaml)
        $popupWin.WindowStartupLocation = [System.Windows.WindowStartupLocation]::Manual
        $popupWin.Left = [System.Windows.SystemParameters]::PrimaryScreenWidth - 460
        $popupWin.Top = [System.Windows.SystemParameters]::PrimaryScreenHeight - 600

        # 保存弹窗引用（必须在事件绑定前）
        $caller = $popupWin
        if ($IsFromTimer) { $script:TimerPopupWindow = $caller } else { $script:TestPopupWindow = $caller }

        $popupTitle = $popupWin.FindName("PopupTitle")
        $popupTitleCenter = $popupWin.FindName("PopupTitleCenter")
        $popupMsg = $popupWin.FindName("PopupMessage")
        $popupSlogan = $popupWin.FindName("PopupSlogan")
        $btnDrank = $popupWin.FindName("PopupDrank")
        $btnSnooze = $popupWin.FindName("PopupSnooze")

        $script:PopupGifElem = $popupWin.FindName("PopupGifBg")
        $gifPath = Join-Path $PSScriptRoot "webwxgetmsgimg.gif.gif"
        if ($script:PopupGifElem -and (Test-Path $gifPath)) {
            try {
                if ($script:GifTimer) { try { $script:GifTimer.Stop() } catch { }; $script:GifTimer = $null }

                Add-Type -AssemblyName System.Drawing
                $gifImg = [System.Drawing.Image]::FromFile($gifPath)
                $dimGuid = $gifImg.FrameDimensionsList[0]
                $dim = New-Object System.Drawing.Imaging.FrameDimension -ArgumentList $dimGuid
                $totalFrames = $gifImg.GetFrameCount($dim)

                $script:GifFrames = New-Object System.Collections.ArrayList
                for ($i = 0; $i -lt $totalFrames; $i++) {
                    $gifImg.SelectActiveFrame($dim, $i) | Out-Null
                    $bmp = New-Object System.Drawing.Bitmap($gifImg)
                    $ms = New-Object System.IO.MemoryStream
                    $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
                    $bytes = $ms.ToArray()
                    $bmp.Dispose(); $ms.Dispose()
                    $bi = New-Object System.Windows.Media.Imaging.BitmapImage
                    $bi.BeginInit()
                    $bi.StreamSource = New-Object System.IO.MemoryStream(,$bytes)
                    $bi.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
                    $bi.EndInit()
                    [void]$script:GifFrames.Add($bi)
                }
                $gifImg.Dispose()

                if ($script:GifFrames.Count -gt 1) {
                    $script:GifTimer = New-Object System.Windows.Threading.DispatcherTimer
                    $script:GifTimer.Interval = New-Object System.TimeSpan(0, 0, 0, 0, 80)
                    $script:GifFrameIdx = 0
                    $tick = {
                        $idx = $script:GifFrameIdx
                        $script:PopupGifElem.Source = $script:GifFrames[$idx]
                        $script:GifFrameIdx = ($idx + 1) % $script:GifFrames.Count
                    }
                    $script:GifTimer.Add_Tick($tick)
                    $script:PopupGifElem.Source = $script:GifFrames[0]
                    $script:GifTimer.Start()
                } else {
                    $script:PopupGifElem.Source = $script:GifFrames[0]
                }

                $popupWin.Add_Closed({
                    try { if ($script:GifTimer) { $script:GifTimer.Stop() } } catch { }
                    $script:GifTimer = $null; $script:GifFrames = $null; $script:PopupGifElem = $null
                })
            }
            catch { }
        }

        if ($popupTitle) { $popupTitle.Text = $Title }
        if ($popupTitleCenter) { $popupTitleCenter.Text = $Title }
        if ($popupMsg) { $popupMsg.Text = $Message }

        # 关闭后清理引用
        $popupWin.Add_Closed({
            param($s, $e)
            if ($script:TimerPopupWindow -eq $s) { $script:TimerPopupWindow = $null }
            if ($script:TestPopupWindow -eq $s) { $script:TestPopupWindow = $null }
        })

        # 拖动
        $popupWin.Add_MouseLeftButtonDown({
            param($s, $e)
            try { [System.Windows.Window]::GetWindow($s).DragMove() } catch {}
        })

        # 已喝水
        $btnDrank.Add_Click({
            param($s, $e)
            $win = [System.Windows.Window]::GetWindow($s)
            if ($script:TimerPopupWindow -eq $win) {
                $script:Settings.DrinkCount = [int]$script:Settings.DrinkCount + 1
                $script:TodayDate = (Get-Date).ToString("yyyy-MM-dd")
                $script:Settings.DrinkDate = $script:TodayDate
                if ($script:UI -and $script:UI["DrinkCountText"]) {
                    $script:UI["DrinkCountText"].Text = [string][int]$script:Settings.DrinkCount
                }
                Update-History
                Start-ReminderTimer
            }
            try { $win.Close() } catch {}
        })

        # 稍后提醒：间隔 = 设置时间的10%，取整最小值1秒
        $btnSnooze.Add_Click({
            param($s, $e)
            $win = [System.Windows.Window]::GetWindow($s)
            if ($script:TimerPopupWindow -eq $win) {
                $interval = [math]::Max(1, [int]($script:Settings.IntervalSeconds / 10))
                Start-ReminderTimer -CustomSeconds $interval
            }
            try { $win.Close() } catch {}
        })

        $popupWin.Show() | Out-Null

        # 播放提示音效
        $soundPath = Join-Path $PSScriptRoot "mambo.m4a"
        if (Test-Path $soundPath) {
            try {
                if ($script:SoundPlayer) { try { $script:SoundPlayer.controls.stop(); $script:SoundPlayer.close() } catch { } }
                $script:SoundPlayer = New-Object -ComObject "WMPlayer.OCX"
                $script:SoundPlayer.settings.AutoStart = $true
                $script:SoundPlayer.settings.volume = 80
                $media = $script:SoundPlayer.newMedia($soundPath)
                $script:SoundPlayer.currentPlaylist.appendItem($media)
                $script:SoundPlayer.controls.play()
            }
            catch { }
        }
    }
    catch {
        $logPath = Join-Path $PSScriptRoot "popup_error.log"
        "$([DateTime]::Now): $($_.Exception.Message)" | Out-File $logPath -Encoding UTF8 -Append
        try {
            $wshell = New-Object -ComObject Wscript.Shell
            $wshell.Popup("${Title}`r`n${Message}", 0, "饮水提示器", 0x40 + 0x1) | Out-Null
        }
        catch { }
    }
}

# ---------- 启动/重置定时器（只设目标时间，不新建 Timer）----------
function Start-ReminderTimer {
    param([int]$CustomSeconds = -1)

    if ($CustomSeconds -gt 0) {
        $script:NextNotifyTime = (Get-Date).AddSeconds($CustomSeconds)
    } else {
        $intervalSec = [math]::Max(1, [int]$script:Settings.IntervalSeconds)
        $script:NextNotifyTime = (Get-Date).AddSeconds($intervalSec)
    }
}

# ---------- 创建持久定时器（只创建一次，永不销毁）----------
function Initialize-Timer {
    if ($script:Timer) { return }
    $script:Timer = New-Object System.Windows.Threading.DispatcherTimer
    $script:Timer.Interval = New-Object System.TimeSpan(0, 0, 1)
    $script:Timer.Add_Tick({
        if ($script:NextNotifyTime -eq $null) { return }
        $now = Get-Date
        $timeUp = $now -ge $script:NextNotifyTime
        if ($script:UI) {
            if (-not $timeUp) {
                $remaining = [math]::Ceiling(($script:NextNotifyTime - $now).TotalSeconds)
                $ts = [System.TimeSpan]::FromSeconds([math]::Max(0, $remaining))
                $script:UI["CountdownText"].Text = "{0:D2}:{1:D2}:{2:D2}" -f $ts.Hours, $ts.Minutes, $ts.Seconds
            } else {
                $script:UI["CountdownText"].Text = "00:00:00"
            }
        }
        if ($timeUp -and -not $script:IsNotifying) {
            $script:IsNotifying = $true
            $script:NextNotifyTime = $null
            $script:UI["CountdownText"].Text = "00:00:00"
            try { Show-ReminderPopup -IsFromTimer $true -Title $script:Settings.NotifyTitle -Message $script:Settings.NotifyMessage } catch { }
            $script:IsNotifying = $false
        }
        $today = $now.ToString("yyyy-MM-dd")
        if ($today -ne $script:TodayDate) {
            $script:TodayDate = $today; $script:Settings.DrinkCount = 0; $script:Settings.DrinkDate = $today
            if ($script:UI -and $script:UI["DrinkCountText"]) { $script:UI["DrinkCountText"].Text = "0" }
            Update-History
        }
    })
    $script:Timer.Start()
}

# ---------- 自动修复本地快捷方式（不怕文件夹移动） ----------
function Update-ProjectShortcut {
    $lnkPath = Join-Path $PSScriptRoot "哈基米饮水提示.lnk"
    try {
        $ws = New-Object -ComObject WScript.Shell
        $lnk = $ws.CreateShortcut($lnkPath)
        $lnk.TargetPath = "powershell.exe"
        $lnk.Arguments = "-ExecutionPolicy Bypass -File `"$($script:ScriptPath)`""
        $lnk.WorkingDirectory = "$PSScriptRoot"
        $lnk.WindowStyle = 7
        $lnk.Description = "饮水提示器 — 定时饮水提醒"
        $icoPath = Join-Path $PSScriptRoot "WaterReminder.ico"
        if (Test-Path $icoPath) { $lnk.IconLocation = "$icoPath, 0" }
        $lnk.Save()
        [Runtime.InteropServices.Marshal]::ReleaseComObject($ws) | Out-Null
    }
    catch { }
}

# ---------- 开机自启管理（启动文件夹方式，无需管理员权限） ----------
function Register-AutoStart {
    $startupDir = [Environment]::GetFolderPath("Startup")
    $lnkPath = Join-Path $startupDir "饮水提示器.lnk"

    try {
        $ws = New-Object -ComObject WScript.Shell
        $lnk = $ws.CreateShortcut($lnkPath)
        $lnk.TargetPath = "powershell.exe"
        $lnk.Arguments = "-ExecutionPolicy Bypass -File `"$($script:ScriptPath)`" -Startup"
        $lnk.WorkingDirectory = "$PSScriptRoot"
        $lnk.WindowStyle = 7
        $lnk.Description = "饮水提示器 — 定时饮水提醒"
        # 设置图标
        $icoPath = Join-Path $PSScriptRoot "WaterReminder.ico"
        if (Test-Path $icoPath) {
            $lnk.IconLocation = "$icoPath, 0"
        }
        $lnk.Save()
        [Runtime.InteropServices.Marshal]::ReleaseComObject($ws) | Out-Null
    }
    catch {
        # 静默
    }
}

function Unregister-AutoStart {
    $startupDir = [Environment]::GetFolderPath("Startup")
    $lnkPath = Join-Path $startupDir "饮水提示器.lnk"
    if (-not (Test-Path $lnkPath)) { return }

    try {
        Remove-Item $lnkPath -Force -ErrorAction SilentlyContinue
    }
    catch {
        # 静默
    }
}

# ============================================================
# ===== 程序入口 =====
# ============================================================

# 隐藏 PowerShell 控制台窗口
Add-Type -Name Window -Namespace Console -MemberDefinition '
[DllImport("user32.dll")]
public static extern bool ShowWindowAsync(IntPtr hWnd, int nCmdShow);
[DllImport("kernel32.dll")]
public static extern IntPtr GetConsoleWindow();
'
$null = [Console.Window]::ShowWindowAsync([Console.Window]::GetConsoleWindow(), 0)

# ===== 单例检测：防止多次打开（Mutex + 信号通知已有窗口）=====
$script:SingletonMutexName = "哈基米饮水提示器_Mutex"
$script:SignalEventName = "哈基米饮水提示器_Signal"
try {
    $script:AppMutex = New-Object System.Threading.Mutex($false, $script:SingletonMutexName)
    $isOnlyInstance = $script:AppMutex.WaitOne(0, $false)
    if (-not $isOnlyInstance) {
        # 已有实例运行 → 发信号让它显示窗口，然后退出
        try {
            $signal = New-Object System.Threading.EventWaitHandle($false, [System.Threading.EventResetMode]::AutoReset, $script:SignalEventName)
            $signal.Set()
            $signal.Dispose()
        } catch { }
        [Environment]::Exit(0)
    }
}
catch { }

# 加载设置
Load-Settings

# 兼容迁移：清理旧的计划任务（如果存在），改用启动文件夹方式
try {
    $oldTask = Get-ScheduledTask -TaskName "饮水提示器" -ErrorAction SilentlyContinue
    if ($oldTask) {
        Unregister-ScheduledTask -TaskName "饮水提示器" -Confirm:$false -ErrorAction SilentlyContinue | Out-Null
    }
} catch { }
# 自动更新本地快捷方式（保证移动文件夹后仍可用）
Update-ProjectShortcut

# 若开启了自启但启动快捷方式不存在，立即创建
if ($script:Settings.AutoStart) {
    Register-AutoStart
}

# 创建窗口
$ui = New-Window

# 创建持久定时器并启动
Initialize-Timer

# 启动后台定时器（设置目标时间）
Start-ReminderTimer

# 带 -Startup 参数启动（开机自启）→ 直接缩小到托盘
if ($args -contains '-Startup') {
    $Window.Hide()
    Show-TrayIcon
}
else {
    # 正常双击运行 → 显示主窗口
    $Window.Show() | Out-Null
}

# 保持进程运行（WPF 消息循环）
[System.Windows.Threading.Dispatcher]::Run()

# （Dispatcher::Run 返回时才会执行到这里，即退出时）
