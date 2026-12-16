# shellcheck shell=bash
# Sourced by system.sh after installing the official Arch packages.
: "${repo:?}" "${install_user:?}"
install -Dm 0644 "$repo/etc/sddm.conf.d/90-desktop.conf" /etc/sddm.conf.d/90-desktop.conf
for file in Main.qml Glass.qml metadata.desktop; do
  install -Dm 0644 "$repo/etc/sddm/themes/glass/$file" "/usr/share/sddm/themes/glass/$file"
done

# Expose only the direct session, keeping its command owned by Hyprland.
session=/usr/share/wayland-sessions/hyprland.desktop
[[ -f $session ]]
install -d -m 0755 /usr/local/share/desktop-sessions
ln -sfn "$session" /usr/local/share/desktop-sessions/hyprland.desktop

# Only the desktop owner writes the greeter preview. The home stays private.
install -d -m 0755 -o "$install_user" /var/lib/desktop-background
systemctl enable sddm.service
systemctl enable getty@tty6.service
