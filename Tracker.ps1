Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Windows.Forms,System.Drawing,Microsoft.VisualBasic
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Schedule.ps1')
$script:dir=Join-Path $env:LOCALAPPDATA 'GateDesktopTracker'
New-Item -ItemType Directory -Force $dir | Out-Null
$script:path=Join-Path $dir 'boards.json'
$mutex=New-Object System.Threading.Mutex($false,'Local\GateDesktopTracker')
try { $owned=$mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $owned=$true }; if(!$owned){exit}
function Log($err){try{Add-Content (Join-Path $dir 'tracker-error.log') "$(Get-Date -Format o) $err $($err.ScriptStackTrace)"}catch{}}
function Brush($s){return ([Windows.Media.BrushConverter]::new().ConvertFromString([string]$s)).Clone()}
function Defaults {return [pscustomobject]@{font='Segoe UI';size=15;foreground='#FFFFFF';background='#28465E';opacity=35;accent='#168BFF'}}
function New-Data {return [pscustomobject]@{id=[guid]::NewGuid().ToString();title='Study notes';start='';end='';items=@();cfg=(Defaults);left=$null;top=$null;width=365;height=460;locked=$false}}
function Save-All { $json=ConvertTo-Json -InputObject ([object[]]$script:boards) -Depth 12; [IO.File]::WriteAllText("$path.tmp",$json,[Text.UTF8Encoding]::new($false)); if(Test-Path $path){[IO.File]::Replace("$path.tmp",$path,"$path.bak")}else{[IO.File]::Move("$path.tmp",$path)} }
function Safe-Save {try{Save-All}catch{Log $_;[void][Windows.MessageBox]::Show("Could not save boards: $_")}}
function Expand-Records($v,$kind) {
 foreach($r in $v){
  if($null -eq $r){continue}
  if($r -is [array]){Expand-Records $r $kind;continue}
  if($r.PSObject.Properties['value']){Expand-Records $r.value $kind;continue}
  if($r.PSObject.Properties[$kind]){$r}
 }
}
function Read-Records($file,$kind){$raw=ConvertFrom-Json -InputObject (Get-Content $file -Raw); Expand-Records $raw $kind}
$script:boards=@()
try {
 if(Test-Path $path){
  $script:boards=@(Read-Records $path 'id')
  if(!$script:boards.Count){throw 'No valid boards found; saved file retained.'}
  Copy-Item $path "$path.recovery-$(Get-Date -Format yyyyMMdd-HHmmssfff)"
 } else {
  $b=New-Data; $legacy=Join-Path $dir 'progress.json'; $prefs=Join-Path $dir 'appearance.json'
  if(Test-Path $legacy){$b.items=@(Read-Records $legacy 'name')}
  if(Test-Path $prefs){$v=ConvertFrom-Json -InputObject (Get-Content $prefs -Raw);foreach($k in @('font','size','foreground','background','opacity','accent')){if($null -ne $v.$k){$b.cfg.$k=$v.$k}}}
  $script:boards=@($b)
 }
 foreach($b in $script:boards){
  $items=@(Expand-Records $b.items 'name' | ForEach-Object {[pscustomobject]@{name=[string]$_.name;done=[bool]$_.done}})
  $b | Add-Member -NotePropertyName locked -NotePropertyValue ([bool]$b.locked) -Force
  $b | Add-Member -NotePropertyName items -NotePropertyValue $items -Force
  foreach($k in @('left','top','width','height')){ $n=0.0; $v=$b.$k; if($null -eq $v -or $v -is [array] -or ![double]::TryParse([string]$v,[ref]$n) -or [double]::IsNaN($n) -or [double]::IsInfinity($n)){$v=$null}else{$v=$n};$b | Add-Member -NotePropertyName $k -NotePropertyValue $v -Force }
 }
 Save-All
} catch {Log $_;[void][Windows.MessageBox]::Show("Cannot read saved boards. Original data was not overwritten. $_");$mutex.ReleaseMutex();exit}
[xml]$script:x=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="365" Height="460" MinWidth="330" MinHeight="350" WindowStyle="None" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False" ResizeMode="NoResize" FontFamily="Segoe UI" Foreground="White">
<Window.Resources>
<SolidColorBrush x:Key="Accent" Color="#168BFF"/>
<Style x:Key="NoteText" TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/><Style.Triggers><DataTrigger Binding="{Binding IsChecked, RelativeSource={RelativeSource AncestorType=CheckBox}}" Value="True"><Setter Property="TextDecorations" Value="Strikethrough"/><Setter Property="Opacity" Value="0.65"/></DataTrigger></Style.Triggers></Style>
<Style TargetType="Button"><Setter Property="Foreground" Value="White"/><Setter Property="Background" Value="#28FFFFFF"/><Setter Property="Padding" Value="12,7"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" Background="{TemplateBinding Background}" CornerRadius="9" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.72"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.5"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
<Style TargetType="TextBox"><Setter Property="Foreground" Value="White"/><Setter Property="CaretBrush" Value="White"/><Setter Property="Background" Value="#18FFFFFF"/><Setter Property="Padding" Value="8,0"/><Setter Property="BorderBrush" Value="#55FFFFFF"/><Setter Property="BorderThickness" Value="1"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border x:Name="B" CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}"><ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="Center" Focusable="False"/></Border><ControlTemplate.Triggers><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="{DynamicResource Accent}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
<Style TargetType="CheckBox"><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox"><Border x:Name="Row" Background="Transparent" CornerRadius="8" Padding="5,7"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="30"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><Grid Width="20" Height="20" VerticalAlignment="Center" HorizontalAlignment="Left"><Ellipse x:Name="Circle" Stroke="White" StrokeThickness="1.5" Fill="Transparent"/><Path x:Name="Tick" Data="M 5,10 L 9,14 L 15,6" Stroke="White" StrokeThickness="2" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Visibility="Collapsed"/></Grid><ContentPresenter Grid.Column="1" VerticalAlignment="Center"/></Grid></Border><ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="Circle" Property="Fill" Value="{DynamicResource Accent}"/><Setter TargetName="Circle" Property="Stroke" Value="{DynamicResource Accent}"/><Setter TargetName="Tick" Property="Visibility" Value="Visible"/></Trigger><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Row" Property="Background" Value="#18FFFFFF"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
</Window.Resources>
<Grid><Border Name="Glass" BorderBrush="#65FFFFFF" BorderThickness="1" CornerRadius="18" Padding="14"><Grid><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
<Grid Name="Header"><StackPanel Margin="0,0,150,0"><TextBlock Name="BoardTitle" TextWrapping="Wrap" Text="Study notes" FontSize="25" FontWeight="SemiBold"/><TextBlock Text="ONE STEP AT A TIME" FontSize="11" Opacity="0.8" Margin="0,4,0,0"/></StackPanel><StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top"><Button Name="Manage" Content="&#xE8A9;" FontFamily="Segoe MDL2 Assets" Padding="8" Margin="0,0,4,0" ToolTip="Manage boards"/><Button Name="NewBoard" Content="+" Padding="10" Margin="0,0,5,0" ToolTip="New board"/><Button Name="Settings" Content="&#xE713;" FontFamily="Segoe MDL2 Assets" ToolTip="Appearance settings" Padding="10"/><Button Name="Close" Content="&#xE8BB;" FontFamily="Segoe MDL2 Assets" ToolTip="Close this board" Margin="5,0,0,0" Padding="10"/></StackPanel></Grid>
<TextBlock Grid.Row="1" Name="Dates" Margin="0,12,0,0" FontSize="12" TextWrapping="Wrap"/><StackPanel Grid.Row="2" Margin="0,12,0,9">
 <TextBlock Name="Stats" FontSize="12" Margin="0,0,0,6"/>
 <Border Background="#15FFFFFF" BorderBrush="#26FFFFFF" BorderThickness="1" Padding="9,6" CornerRadius="9">
  <StackPanel>
   <DockPanel LastChildFill="True">
    <Ellipse Name="ScheduleDot" Width="7" Height="7" Fill="#168BFF" Margin="0,0,7,0" VerticalAlignment="Center"/>
    <TextBlock Name="ScheduleStatus" FontSize="12" FontWeight="SemiBold" TextWrapping="Wrap"/>
   </DockPanel>
   <TextBlock Name="ScheduleTarget" FontSize="11" Margin="14,3,0,0" Opacity="0.9" TextWrapping="Wrap"/>
  </StackPanel>
 </Border>
</StackPanel><Border Grid.Row="3" Background="#30FFFFFF" Height="5" CornerRadius="3"><Grid Name="Track"><Border Name="Fill" Background="{DynamicResource Accent}" HorizontalAlignment="Left" CornerRadius="3" Width="0"/></Grid></Border>
<Grid Grid.Row="4"><TextBlock Name="Empty" Text="A fresh start. Add your first goal below." TextWrapping="Wrap" Opacity="0.8" Margin="0,22,0,14"/>
<ScrollViewer Name="Scroll"  VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Margin="0,10,0,0"><ScrollViewer.Resources>
<Style TargetType="{x:Type ScrollBar}">
 <Setter Property="Width" Value="12"/>
 <Setter Property="Background" Value="Transparent"/>
 <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="{x:Type ScrollBar}">
  <Grid Background="Transparent" Margin="0,2">
   <Border x:Name="Rail" Width="4" CornerRadius="2" Background="#12FFFFFF" HorizontalAlignment="Center"/>
   <Track x:Name="PART_Track" IsDirectionReversed="True" Orientation="Vertical" Focusable="False">
    <Track.DecreaseRepeatButton><RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/></Track.DecreaseRepeatButton>
    <Track.IncreaseRepeatButton><RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/></Track.IncreaseRepeatButton>
    <Track.Thumb><Thumb MinHeight="24" Focusable="False"><Thumb.Template><ControlTemplate TargetType="{x:Type Thumb}">
     <Grid Background="Transparent"><Border x:Name="Pill" Width="4" HorizontalAlignment="Center" CornerRadius="4" Background="#99FFFFFF"/></Grid>
     <ControlTemplate.Triggers>
      <DataTrigger Binding="{Binding IsMouseOver, RelativeSource={RelativeSource AncestorType={x:Type ScrollBar}}}" Value="True"><Setter TargetName="Pill" Property="Width" Value="8"/><Setter TargetName="Pill" Property="Background" Value="#CCFFFFFF"/></DataTrigger>
      <Trigger Property="IsDragging" Value="True"><Setter TargetName="Pill" Property="Width" Value="8"/><Setter TargetName="Pill" Property="Background" Value="#FFFFFFFF"/></Trigger>
     </ControlTemplate.Triggers>
    </ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
   </Track>
  </Grid>
  <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Rail" Property="Width" Value="8"/><Setter TargetName="Rail" Property="Background" Value="#24FFFFFF"/></Trigger></ControlTemplate.Triggers>
 </ControlTemplate></Setter.Value></Setter>
</Style>
</ScrollViewer.Resources><StackPanel Name="Items"/></ScrollViewer></Grid>
<Grid Grid.Row="5" Margin="0,14,0,0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="48"/></Grid.ColumnDefinitions><TextBox Name="NewItem" MinHeight="42" VerticalContentAlignment="Center"/><TextBlock Name="Hint" Text="Add a note or topic..." IsHitTestVisible="False" Opacity="0.65" Margin="9,0,0,0" VerticalAlignment="Center" FontSize="{Binding FontSize, ElementName=NewItem}"/><Button Name="Add" Grid.Column="1" Content="+" FontSize="21" Background="{DynamicResource Accent}" Margin="7,0,0,0" Padding="0"/></Grid>
<TextBlock Grid.Row="6" Margin="0,13,22,0" Text="Right-click to edit / Drag header to move" FontSize="10" Opacity="0.7" TextWrapping="Wrap"/>
<Thumb Grid.Row="6" Name="Grip" Width="18" Height="18" HorizontalAlignment="Right" VerticalAlignment="Bottom" Cursor="SizeNWSE"><Thumb.Template><ControlTemplate TargetType="Thumb"><Grid Background="Transparent"><Path Data="M 4,16 L 16,4 M 10,16 L 16,10" Stroke="#AAFFFFFF" StrokeThickness="2"/></Grid></ControlTemplate></Thumb.Template></Thumb></Grid></Border><Thumb Name="EdgeL" Width="5" HorizontalAlignment="Left" Margin="0,12,0,12" Cursor="SizeWE"><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="Transparent"/></ControlTemplate></Thumb.Template></Thumb><Thumb Name="EdgeR" Width="5" HorizontalAlignment="Right" Margin="0,12,0,12" Cursor="SizeWE"><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="Transparent"/></ControlTemplate></Thumb.Template></Thumb><Thumb Name="EdgeT" Height="5" VerticalAlignment="Top" Margin="12,0,12,0" Cursor="SizeNS"><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="Transparent"/></ControlTemplate></Thumb.Template></Thumb><Thumb Name="EdgeB" Height="5" VerticalAlignment="Bottom" Margin="12,0,12,0" Cursor="SizeNS"><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="Transparent"/></ControlTemplate></Thumb.Template></Thumb><Thumb Name="CornerTL" Width="12" Height="12" HorizontalAlignment="Left" VerticalAlignment="Top" Cursor="SizeNWSE"><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="Transparent"/></ControlTemplate></Thumb.Template></Thumb><Thumb Name="CornerTR" Width="12" Height="12" HorizontalAlignment="Right" VerticalAlignment="Top" Cursor="SizeNESW"><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="Transparent"/></ControlTemplate></Thumb.Template></Thumb><Thumb Name="CornerBL" Width="12" Height="12" HorizontalAlignment="Left" VerticalAlignment="Bottom" Cursor="SizeNESW"><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="Transparent"/></ControlTemplate></Thumb.Template></Thumb><Thumb Name="CornerBR" Width="12" Height="12" HorizontalAlignment="Right" VerticalAlignment="Bottom" Cursor="SizeNWSE"><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="Transparent"/></ControlTemplate></Thumb.Template></Thumb></Grid></Window>
'@
$script:app=New-Object Windows.Application
$script:app.ShutdownMode='OnExplicitShutdown'
$script:app.Dispatcher.Add_UnhandledException({param($s,$e) Log $e.Exception; $e.Handled=$true;[void][Windows.MessageBox]::Show('Study Notes error. See tracker-error.log.')})
$script:windows=@{}
function Update-Schedule($w) {
    $board=$w.Tag
    $tasks=@($board.items | Where-Object { $_ -and -not [string]::IsNullOrWhiteSpace([string]$_.name) })
    $done=@($tasks | Where-Object { $_.done }).Count
    $result=Get-StudySchedule -StartDate ([string]$board.start) -EndDate ([string]$board.end) -Total $tasks.Count -Completed $done
    $w.FindName('ScheduleStatus').Text=$result.Status
    $w.FindName('ScheduleTarget').Text=$result.TargetText
    $color=switch($result.State){
        'Overdue' {'#FF7777'}
        'InvalidDates' {'#FFBF69'}
        'DueToday' {'#FFBF69'}
        'Completed' {'#55D6A0'}
        'Upcoming' {'#B9A7FF'}
        'NoDeadline' {'#A0B3C3'}
        default { [string]$board.cfg.accent }
    }
    $w.FindName('ScheduleDot').Fill=Brush $color
    $w.FindName('ScheduleTarget').ToolTip='Pending tasks divided by remaining calendar days, rounded up. The deadline is included; before the start date, only scheduled days count.'
}
function Stats($w){$b=$w.Tag;$n=@($b.items|Where-Object {$_.done}).Count;$total=@($b.items).Count;$r=0;if($total){$r=$n/$total};$w.FindName('Stats').Text="$n of $total completed / $([math]::Round($r*100))%";$w.FindName('Fill').Width=[math]::Max(0,$w.FindName('Track').ActualWidth*$r);$w.FindName('Empty').Visibility=if($total){'Collapsed'}else{'Visible'};Update-Schedule $w}
function Appearance($w){$b=$w.Tag;$c=$b.cfg;$w.FontFamily=[Windows.Media.FontFamily]::new($c.font);$w.FontSize=[double]$c.size;$w.Foreground=Brush $c.foreground;$w.Resources['Accent']=Brush $c.accent;$br=Brush $c.background;$br.Opacity=[double]$c.opacity/100;$w.FindName('Glass').Background=$br;$w.FindName('NewItem').Foreground=$w.Foreground;$w.FindName('NewItem').CaretBrush=$w.Foreground;$w.FindName('BoardTitle').Text=$b.title;$w.FindName('Dates').Text=if($b.start -or $b.end){"$($b.start)  -  $($b.end)"}else{'No dates set - open settings'};foreach($cb in $w.FindName('Items').Children){$cb.Foreground=$w.Foreground}}
function Render($w){$b=$w.Tag;$p=$w.FindName('Items');$p.Children.Clear();foreach($item in @($b.items)){if(!$item -or [string]::IsNullOrWhiteSpace([string]$item.name)){continue};$cb=New-Object Windows.Controls.CheckBox;$cb.Tag=@{board=$w;item=$item};$cb.IsChecked=[bool]$item.done;$cb.Foreground=$w.Foreground;$t=New-Object Windows.Controls.TextBlock;$t.Text=$item.name;$t.Style=$w.Resources['NoteText'];$cb.Content=$t;$cb.Add_Click({param($s,$e) try{$s.Tag.item.done=[bool]$s.IsChecked;Safe-Save;Stats $s.Tag.board}catch{Log $_}});$menu=New-Object Windows.Controls.ContextMenu;foreach($action in @('Edit note','Remove note')){$m=New-Object Windows.Controls.MenuItem;$m.Header=$action;$m.Tag=$cb.Tag;$m.Add_Click({param($s,$e) $win=$s.Tag.board;$item=$s.Tag.item;if($s.Header -eq 'Edit note'){$v=[Microsoft.VisualBasic.Interaction]::InputBox('Edit note','Study notes',$item.name);if($v.Trim()){$item.name=$v.Trim()}}elseif([Windows.MessageBox]::Show('Remove note?','Study notes','YesNo') -eq 'Yes'){$win.Tag.items=@($win.Tag.items|Where-Object {$_ -ne $item})};Safe-Save;Render $win});[void]$menu.Items.Add($m)};$cb.ContextMenu=$menu;[void]$p.Children.Add($cb)};Stats $w}
function Add-Topic($w){$entry=$w.FindName('NewItem');$v=$entry.Text.Trim();if($v){$w.Tag.items=@($w.Tag.items)+@([pscustomobject]@{name=$v;done=$false});$entry.Clear();Safe-Save;Render $w}}
function Settings($w){$b=$w.Tag;$d=New-Object Windows.Window;$d.Title='Board settings';$d.Width=390;$d.Height=650;$d.Owner=$w;$d.WindowStartupLocation='CenterOwner';$d.FontFamily='Segoe UI';$d.FontSize=14;$scroll=New-Object Windows.Controls.ScrollViewer;$p=New-Object Windows.Controls.StackPanel;$p.Margin='20';$scroll.Content=$p;$d.Content=$scroll;$controls=@{};foreach($key in @('title','start','end','font','size','foreground','background','accent','opacity')){$l=New-Object Windows.Controls.TextBlock;$l.Text=@{title='Board title';start='Start date';end='End date';font='Font family';size='Font size (10-28)';foreground='Text color';background='Panel color';accent='Completion color';opacity='Opacity (10-100%)'}[$key];$l.Margin='0,7,0,3';[void]$p.Children.Add($l);if($key -in @('start','end')){$c=New-Object Windows.Controls.DatePicker;if($b.$key){$c.SelectedDate=[datetime]::ParseExact($b.$key,'yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture)}}elseif($key -eq 'font'){$c=New-Object Windows.Controls.ComboBox;$c.IsEditable=$true;foreach($f in [Windows.Media.Fonts]::SystemFontFamilies){[void]$c.Items.Add($f.Source)};$c.Text=$b.cfg.font}elseif($key -in @('foreground','background','accent')){$c=New-Object Windows.Controls.Button;$c.Content=$b.cfg.$key;$c.Add_Click({param($s,$e) $picker=New-Object System.Windows.Forms.ColorDialog;try{$picker.FullOpen=$true;$picker.Color=[Drawing.ColorTranslator]::FromHtml([string]$s.Content);if($picker.ShowDialog() -eq 'OK'){$s.Content=[Drawing.ColorTranslator]::ToHtml($picker.Color)}}finally{$picker.Dispose()}})}else{$c=New-Object Windows.Controls.TextBox;$c.Text=if($key -eq 'title'){$b.title}else{[string]$b.cfg.$key}};$c.MinHeight=29;[void]$p.Children.Add($c);$controls[$key]=$c};$save=New-Object Windows.Controls.Button;$save.Content='Save board';$save.Height=34;$save.Margin='0,14,0,5';$save.Tag=@{dialog=$d;board=$w;controls=$controls};$save.Add_Click({param($s,$e) $q=$s.Tag;$c=$q.controls;$b=$q.board.Tag;$size=0;$op=0;if(!$c.title.Text.Trim() -or ![int]::TryParse($c.size.Text,[ref]$size) -or $size -lt 10 -or $size -gt 28 -or ![int]::TryParse($c.opacity.Text,[ref]$op) -or $op -lt 10 -or $op -gt 100 -or ($c.start.SelectedDate -and $c.end.SelectedDate -and $c.start.SelectedDate -gt $c.end.SelectedDate)){[void][Windows.MessageBox]::Show('Check title, dates, font size and opacity.');return};$b.title=$c.title.Text.Trim();foreach($k in @('start','end')){$b.$k=if($c[$k].SelectedDate){$c[$k].SelectedDate.ToString('yyyy-MM-dd')}else{''}};$b.cfg.font=$c.font.Text;$b.cfg.size=$size;$b.cfg.opacity=$op;foreach($k in @('foreground','background','accent')){$b.cfg.$k=[string]$c[$k].Content};Appearance $q.board;Stats $q.board;Safe-Save;$q.dialog.Close()});[void]$p.Children.Add($save);$del=New-Object Windows.Controls.Button;$del.Content='Delete this board';$del.Height=30;$del.Tag=@{dialog=$d;board=$w};$del.Add_Click({param($s,$e) if([Windows.MessageBox]::Show('Permanently delete this board and its tasks?','Study notes','YesNo') -eq 'Yes'){$win=$s.Tag.board;$s.Tag.dialog.Close();$script:boards=@($script:boards|Where-Object {$_.id -ne $win.Tag.id});[void]$script:windows.Remove($win.Tag.id);$win.Close();if(!$script:boards.Count){$new=New-Data;$script:boards=@($new);Show-Board $new};Safe-Save;if(!$script:windows.Count){Manage-Boards;if(!$script:windows.Count){$script:app.Shutdown()}}}});[void]$p.Children.Add($del);[void]$d.ShowDialog()}
function Manage-Boards {
 $d=New-Object Windows.Window; $d.Title='StudyNotes 1.0.0 RC2 - Manage boards'; $d.Width=390; $d.Height=420; $d.WindowStartupLocation='CenterScreen'; $d.FontFamily='Segoe UI'
 $p=New-Object Windows.Controls.StackPanel; $p.Margin='16'; $scroll=New-Object Windows.Controls.ScrollViewer; $scroll.Content=$p; $d.Content=$scroll
 foreach($b in @($script:boards)){
  $btn=New-Object Windows.Controls.Button; $btn.Content="Open: $($b.title) ($($b.start) - $($b.end))"; $btn.Tag=@{board=$b;dialog=$d}; $btn.Margin='0,4,0,4'; $btn.Add_Click({param($s,$e) Show-Board $s.Tag.board; $s.Tag.dialog.Close()}); [void]$p.Children.Add($btn)
 }
 $new=New-Object Windows.Controls.Button; $new.Content='New board'; $new.Margin='0,10,0,4'; $new.Tag=$d; $new.Add_Click({param($s,$e) $b=New-Data; $script:boards+=@($b); Safe-Save; Show-Board $b; $s.Tag.Close()}); [void]$p.Children.Add($new)
 $exit=New-Object Windows.Controls.Button; $exit.Content='Exit application'; $exit.Add_Click({Safe-Save; $script:app.Shutdown()}); [void]$p.Children.Add($exit); [void]$d.ShowDialog()
}
function Show-Board($b){if($script:windows.ContainsKey($b.id)){[void]$script:windows[$b.id].Activate();return};$w=[Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $script:x));$w.Tag=$b;$script:windows[$b.id]=$w;foreach($name in @('Add','NewItem','Settings','NewBoard','Close','Header','Track','Manage')){$w.FindName($name).Tag=$w};$w.FindName('Add').Add_Click({param($s,$e) Add-Topic $s.Tag});$w.FindName('NewItem').Add_KeyDown({param($s,$e) if($e.Key -eq 'Enter'){$e.Handled=$true;Add-Topic $s.Tag}});$w.FindName('NewItem').Add_TextChanged({param($s,$e) $s.Tag.FindName('Hint').Visibility=if($s.Text.Length -or $s.IsKeyboardFocused){'Collapsed'}else{'Visible'}});$w.FindName('NewItem').Add_GotKeyboardFocus({param($s,$e) $s.Tag.FindName('Hint').Visibility='Collapsed'});$w.FindName('NewItem').Add_LostKeyboardFocus({param($s,$e) if(!$s.Text.Length){$s.Tag.FindName('Hint').Visibility='Visible'}});$w.FindName('Manage').Add_Click({Manage-Boards});$w.FindName('Settings').Add_Click({param($s,$e) Settings $s.Tag});$w.FindName('NewBoard').Add_Click({param($s,$e) $new=New-Data;$new.left=$s.Tag.Left-($s.Tag.Width+20);$new.top=$s.Tag.Top;$script:boards+=@($new);Show-Board $new;Safe-Save;Settings $script:windows[$new.id]});$w.FindName('Close').Add_Click({param($s,$e) $win=$s.Tag; Safe-Save; $win.Close(); if(!$script:windows.Count){Manage-Boards; if(!$script:windows.Count){$script:app.Shutdown()}}});$w.Add_Closed({param($s,$e) [void]$script:windows.Remove($s.Tag.id)});$menu=New-Object Windows.Controls.ContextMenu; $manage=New-Object Windows.Controls.MenuItem; $manage.Header='Manage boards'; $manage.Add_Click({Manage-Boards}); [void]$menu.Items.Add($manage); $exit=New-Object Windows.Controls.MenuItem; $exit.Header='Exit application'; $exit.Add_Click({Safe-Save;$script:app.Shutdown()}); [void]$menu.Items.Add($exit); $lock=New-Object Windows.Controls.MenuItem;$lock.Header='Lock position and size';$lock.IsCheckable=$true;$lock.IsChecked=[bool]$b.locked;$lock.Tag=$w;$lock.Add_Click({param($s,$e) $s.Tag.Tag.locked=[bool]$s.IsChecked;Safe-Save});[void]$menu.Items.Add($lock);$w.FindName('Header').ContextMenu=$menu;$w.FindName('Header').Add_MouseLeftButtonDown({param($s,$e) try{if($s.Tag.Tag.locked){return};$s.Tag.DragMove();$s.Tag.Tag.left=$s.Tag.Left;$s.Tag.Tag.top=$s.Tag.Top;Safe-Save}catch{Log $_}});$w.FindName('Track').Add_SizeChanged({param($s,$e) Stats $s.Tag});$area=[Windows.SystemParameters]::WorkArea;$w.Left=if($null -eq $b.left){$area.Right-390}else{[math]::Max($area.Left,[math]::Min($area.Right-365,[double]$b.left))};$w.Top=if($null -eq $b.top){$area.Top+25}else{[math]::Max($area.Top,[math]::Min($area.Bottom-160,[double]$b.top))};$w.Width=if($null -eq $b.width){365}else{[math]::Max(330,[math]::Min($area.Width,[double]$b.width))};$w.Height=if($null -eq $b.height){460}else{[math]::Max($w.MinHeight,[math]::Min($area.Height,[double]$b.height))};$w.Left=[math]::Max($area.Left,[math]::Min($area.Right-$w.Width,$w.Left));$w.Top=[math]::Max($area.Top,[math]::Min($area.Bottom-$w.Height,$w.Top));foreach($name in @('Grip','EdgeL','EdgeR','EdgeT','EdgeB','CornerTL','CornerTR','CornerBL','CornerBR')){$thumb=$w.FindName($name);$thumb.Tag=$w;$thumb.Add_DragDelta({param($s,$e) $win=$s.Tag;if($win.Tag.locked){return};$n=$s.Name;$dx=$e.HorizontalChange;$dy=$e.VerticalChange;if($n -in @('EdgeL','CornerTL','CornerBL')){$v=[math]::Max($win.MinWidth,$win.Width-$dx);$win.Left+=$win.Width-$v;$win.Width=$v}elseif($n -in @('Grip','EdgeR','CornerTR','CornerBR')){$win.Width=[math]::Max($win.MinWidth,$win.Width+$dx)};if($n -in @('EdgeT','CornerTL','CornerTR')){$v=[math]::Max($win.MinHeight,$win.Height-$dy);$win.Top+=$win.Height-$v;$win.Height=$v}elseif($n -in @('Grip','EdgeB','CornerBL','CornerBR')){$win.Height=[math]::Max($win.MinHeight,$win.Height+$dy)}});$thumb.Add_DragCompleted({param($s,$e) $win=$s.Tag;$win.Tag.width=$win.Width;$win.Tag.height=$win.Height;$win.Tag.left=$win.Left;$win.Tag.top=$win.Top;Safe-Save})};Appearance $w;Render $w;$w.Show()}
$script:scheduleTimer=New-Object System.Windows.Threading.DispatcherTimer
$script:scheduleTimer.Interval=[timespan]::FromSeconds(60)
$script:scheduleTimer.Add_Tick({
    foreach($openWindow in @($script:windows.Values)){
        try{Update-Schedule $openWindow}catch{Log $_}
    }
})
try{foreach($b in @($script:boards)){Show-Board $b};$script:scheduleTimer.Start();[void]$script:app.Run()}catch{Log $_;[void][Windows.MessageBox]::Show("Startup error: $_")}finally{$script:scheduleTimer.Stop();$mutex.ReleaseMutex();$mutex.Dispose()}
