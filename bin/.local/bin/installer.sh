omarchy update -y
omarchy remove preinstalls
omarchy install browser brave
omarchy install service signal
omarchy install service tailscale

yay -S brave-debloater
yay -S r cmake gcc-fortran stow rstudio-desktop-bin quarto-cli-bin zettlr pika-backup zotero-bin bibata-cursor-theme-bin snapgene
quarto install tinytex

omarchy plugin add https://github.com/pjgeutjens/omarchy-clockwork.git --enable
