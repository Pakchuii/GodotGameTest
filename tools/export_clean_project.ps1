# ==========================================
# 自动生成精简版 GitHub 部署仓库脚本 Export Clean GitHub Repo
# ==========================================
# 用法: 在 PowerShell 中运行 `.\tools\export_clean_project.ps1`
# 该脚本会自动剔除 .godot 缓存、临时文件与冗余的大型资源，创建一个适合提交到 GitHub 的干净项目包。

$SourceDir = Get-Location
$TargetDir = Join-Path (Get-Item $SourceDir).Parent.FullName "Godot_Tactical_Game_Clean_GitHub"

Write-Host "🚀 开始清理并导出 GitHub 专用精简项目..." -ForegroundColor Cyan
Write-Host "源路径: $SourceDir" -ForegroundColor Gray
Write-Host "目标路径: $TargetDir" -ForegroundColor Gray

if (Test-Path $TargetDir) {
    Remove-Item -Path $TargetDir -Recurse -Force
}

# 复制核心项目结构（过滤掉 .godot, .git, 临时文件）
Robocopy.exe "$SourceDir" "$TargetDir" /E /XD ".godot" ".git" ".vs" ".vscode" ".gemini" /XF "*.tmp" "*.bak" "*.import" "*.user"

Write-Host "✅ 干净项目导出成功！目标目录位于:" -ForegroundColor Green
Write-Host "$TargetDir" -ForegroundColor Yellow
Write-Host ""
Write-Host "💡 接下来您可以直接在目标目录下执行以下命令推送至 GitHub:" -ForegroundColor Cyan
Write-Host "   cd $TargetDir" -ForegroundColor White
Write-Host "   git init" -ForegroundColor White
Write-Host "   git add ." -ForegroundColor White
Write-Host "   git commit -m 'Initial release of Godot 4 Cyberpunk Tactical FPS Project'" -ForegroundColor White
Write-Host "   git remote add origin <你的GitHub仓库URL>" -ForegroundColor White
Write-Host "   git push -u origin main" -ForegroundColor White
