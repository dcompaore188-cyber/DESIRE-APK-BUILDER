#!/data/data/com.termux/files/usr/bin/bash
# DÉSIRÉ DIGITAL SERVICE — APK BUILDER
# Installateur Termux + Ubuntu proot pour préparer un environnement Android.
set -Eeuo pipefail

APP_NAME="DÉSIRÉ DIGITAL SERVICE"
SCRIPT_NAME="APK BUILDER"
PASSWORD_EXPECTED="desire05"
UBUNTU_SCRIPT="$PREFIX/tmp/desire-digital-ubuntu-setup.sh"

# Couleurs (désactivées automatiquement si la sortie n'est pas un terminal).
if [[ -t 1 ]]; then
  C_RED=$'\033[1;31m'; C_GREEN=$'\033[1;32m'; C_YELLOW=$'\033[1;33m'
  C_BLUE=$'\033[1;34m'; C_CYAN=$'\033[1;36m'; C_PURPLE=$'\033[1;35m'
  C_BOLD=$'\033[1m'; C_RESET=$'\033[0m'
else
  C_RED=''; C_GREEN=''; C_YELLOW=''; C_BLUE=''; C_CYAN=''; C_PURPLE=''; C_BOLD=''; C_RESET=''
fi

START_TIME=$SECONDS
format_duration() { local seconds="$1"; printf "%02dh %02dmin %02ds" "$((seconds / 3600))" "$(((seconds % 3600) / 60))" "$((seconds % 60))"; }
step=0
total=7
ok()   { printf '%s[OK]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
info() { printf '%s[INFO]%s %s\n' "$C_CYAN" "$C_RESET" "$*"; }
warn() { printf '%s[ATTENTION]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
fail() { printf '%s[ERREUR]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
step() {
  step=$((step+1))
  printf '\n%sDÉSIRÉ DIGITAL SERVICE%s %s[%d/%d]%s %s\n' "$C_CYAN" "$C_RESET" "$C_PURPLE" "$step" "$total" "$C_RESET" "$*"
}
has_cmd() { command -v "$1" >/dev/null 2>&1; }

trap 'rc=$?; fail "Arrêt à la ligne ${LINENO} (code ${rc}). Lis le message ci-dessus, corrige le problème puis relance le script."; exit "$rc"' ERR

clear 2>/dev/null || true
printf '%s\n' "${C_CYAN}============================================================${C_RESET}"
printf '%s\n' "${C_CYAN}             DÉSIRÉ DIGITAL SERVICE${C_RESET}"
printf '%s\n' "${C_BOLD}                    APK BUILDER${C_RESET}"
printf '%s\n' "${C_YELLOW}              SIGNATURE CRÉÉ PAR DÉSIRÉ${C_RESET}"
printf '%s\n' "${C_CYAN}============================================================${C_RESET}"
printf '\n'
warn "Le mot de passe est un simple verrou local : il est visible dans le fichier du script."
info "Durée estimée : environ 20 à 60 minutes selon la connexion et les composants déjà installés."
info "Le temps réel sera affiché à la fin."
read -r -s -p "Mot de passe requis : " entered_password
printf '\n'
if [[ "$entered_password" != "$PASSWORD_EXPECTED" ]]; then
  fail "Mot de passe incorrect. Installation annulée."
  exit 1
fi
ok "Mot de passe accepté."

printf '\n%s--- MODE D’INSTALLATION --- %s\n' "$C_CYAN" "$C_RESET"
printf '%s1)%s Outils essentiels pour créer un APK (avec Ubuntu)\n' "$C_GREEN" "$C_RESET"
printf '%s2)%s Tous les outils du script (installation complète)\n' "$C_GREEN" "$C_RESET"
printf '\n'
read -r -p "Choisis 1 ou 2 : " INSTALL_MODE
case "$INSTALL_MODE" in
  1) INSTALL_MODE="essential"; ok "Mode essentiel APK sélectionné." ;;
  2) INSTALL_MODE="full"; ok "Mode installation complète sélectionné." ;;
  *) fail "Choix invalide. Relance le script et choisis 1 ou 2."; exit 1 ;;
esac

if [[ -z "${PREFIX:-}" || "$PREFIX" != *com.termux* ]]; then
  warn "Ce script doit être lancé depuis l'application Termux officielle."
  warn "Ouvre Termux, puis relance le script."
  exit 1
fi

step "Vérification de Termux et mise à jour"
if ! has_cmd pkg; then fail "La commande pkg est introuvable. Vérifie ton installation de Termux."; exit 1; fi
pkg update -y
pkg upgrade -y
ok "Termux est à jour."

step "Installation des outils Termux"
if [[ "$INSTALL_MODE" == "essential" ]]; then
  termux_packages=(bash coreutils curl wget tar unzip proot proot-distro grep sed)
else
  termux_packages=(bash coreutils curl wget git nano tar unzip zip proot proot-distro python clang make cmake pkg-config openssh rsync findutils grep sed gawk)
fi
for package in "${termux_packages[@]}"; do
  if dpkg -s "$package" >/dev/null 2>&1; then
    ok "$package déjà installé — étape ignorée."
  else
    info "Installation de $package..."
    pkg install -y "$package"
    ok "$package installé."
  fi
done

step "Configuration de l'accès au stockage"
if [[ -d "$HOME/storage/shared" ]]; then
  ok "Le raccourci vers le stockage existe déjà."
else
  info "Android peut afficher une demande d'autorisation. Accepte-la si elle apparaît."
  termux-setup-storage || warn "Demande de stockage non confirmée. Tu pourras l'activer dans les paramètres Android."
fi
if [[ -d "$HOME/storage/shared" ]]; then
  ok "Stockage accessible : $HOME/storage/shared"
else
  warn "Stockage non détecté. Vérifie Android > Applications > Termux > Autorisations > Photos et vidéos/Fichiers."
fi

step "Installation d'Ubuntu dans proot-distro"
if proot-distro login ubuntu -- /bin/true >/dev/null 2>&1; then
  ok "Ubuntu fonctionne déjà — étape ignorée."
else
  if [[ -d "$PREFIX/var/lib/proot-distro/installed-rootfs/ubuntu" ]]; then
    fail "Ubuntu existe mais ne démarre pas. Aucun fichier supprimé."
    exit 1
  fi
  proot-distro install ubuntu:24.04
  ok "Ubuntu installé."
fi
ok "Connexion Ubuntu vérifiée."

step "Préparation du programme d'installation Ubuntu"
cat > "$UBUNTU_SCRIPT" <<'UBUNTU_SETUP'
#!/usr/bin/env bash
set -Eeuo pipefail
APP_NAME="DÉSIRÉ DIGITAL SERVICE"
INSTALL_MODE="${DESIRE_INSTALL_MODE:-full}"
if [[ -t 1 ]]; then
  G=$'\033[1;32m'; Y=$'\033[1;33m'; R=$'\033[1;31m'; B=$'\033[1;36m'; P=$'\033[1;35m'; Z=$'\033[0m'
else G=''; Y=''; R=''; B=''; P=''; Z=''; fi
ok(){ printf '%s[OK]%s %s\n' "$G" "$Z" "$*"; }
info(){ printf '%s[INFO]%s %s\n' "$B" "$Z" "$*"; }
warn(){ printf '%s[ATTENTION]%s %s\n' "$Y" "$Z" "$*"; }
fail(){ printf '%s[ERREUR]%s %s\n' "$R" "$Z" "$*" >&2; }
trap 'rc=$?; fail "Échec Ubuntu à la ligne ${LINENO} (code ${rc}). Corrige le problème puis relance l’installateur."; exit "$rc"' ERR

printf '\n%s--- CONFIGURATION UBUNTU : APK BUILDER --- %s\n' "$P" "$Z"
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get upgrade -y

# Outils Android natifs pour Ubuntu ARM64
if [[ "$(dpkg --print-architecture)" == "arm64" ]]; then
  info "Installation des outils Android ARM64..."
  apt-get install -y adb fastboot
  command -v adb >/dev/null 2>&1 || { fail "ADB ARM64 introuvable."; exit 1; }
  command -v fastboot >/dev/null 2>&1 || { fail "Fastboot ARM64 introuvable."; exit 1; }
  ok "ADB et Fastboot ARM64 installés."
fi

if [[ "$INSTALL_MODE" == "essential" ]]; then
  base_packages=(ca-certificates curl wget unzip zip tar git python3)
else
  base_packages=(ca-certificates curl wget unzip zip tar git python3 python3-pip python3-venv build-essential pkg-config cmake ninja-build file libc6 libstdc++6 zlib1g)
fi
for p in "${base_packages[@]}"; do
  if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed'; then
    ok "$p déjà installé — étape ignorée."
  else
    info "Installation de $p..."
    apt-get install -y "$p"
    ok "$p installé."
  fi
done

# Java 21: installer depuis les dépôts si disponible, sinon utiliser Temurin 21.
if command -v java >/dev/null 2>&1 && java -version 2>&1 | grep -qE 'version "21|openjdk 21'; then
  ok "Java 21 déjà installé — étape ignorée."
else
  info "Recherche de Java JDK 21..."
  if apt-cache show openjdk-21-jdk >/dev/null 2>&1; then
    apt-get install -y openjdk-21-jdk
  else
    warn "Java 21 n'est pas disponible dans les dépôts actifs. Téléchargement d'Eclipse Temurin 21."
    arch="$(dpkg --print-architecture)"
    case "$arch" in
      arm64) temurin_arch="aarch64" ;;
      amd64) temurin_arch="x64" ;;
      *) fail "Architecture Ubuntu non prise en charge pour Temurin : $arch"; exit 1 ;;
    esac
    java_dir="/opt/jdk-21"
    tmp="$(mktemp -d)"
    curl -fL --retry 5 --retry-all-errors --retry-delay 3 --connect-timeout 30 "https://api.adoptium.net/v3/binary/latest/21/ga/linux/${temurin_arch}/jdk/hotspot/normal/eclipse" -o "$tmp/jdk.tar.gz"
    mkdir -p "$java_dir"
    tar -xzf "$tmp/jdk.tar.gz" --strip-components=1 -C "$java_dir"
    rm -rf "$tmp"
    ln -sfn "$java_dir" /opt/java-21
  fi
fi
if command -v java >/dev/null 2>&1; then
  JAVA_BIN="$(readlink -f "$(command -v java)")"
  if [[ "$JAVA_BIN" == *"/bin/java" ]]; then JAVA_HOME_DETECTED="${JAVA_BIN%/bin/java}"; else JAVA_HOME_DETECTED="/opt/java-21"; fi
else
  JAVA_HOME_DETECTED="/opt/java-21"
fi
if [[ -x /opt/java-21/bin/java ]]; then JAVA_HOME_DETECTED="/opt/java-21"; fi
if [[ ! -x "$JAVA_HOME_DETECTED/bin/java" ]]; then
  fail "Java est introuvable après installation."; exit 1
fi
cat > /etc/profile.d/desire-android.sh <<EOF
export JAVA_HOME="$JAVA_HOME_DETECTED"
export PATH="\$JAVA_HOME/bin:\$PATH"
export ANDROID_HOME="/root/android-sdk"
export ANDROID_SDK_ROOT="\$ANDROID_HOME"
export PATH="/usr/lib/android-sdk/platform-tools:\$ANDROID_HOME/cmdline-tools/latest/bin:\$ANDROID_HOME/platform-tools:\$PATH"
EOF
export JAVA_HOME="$JAVA_HOME_DETECTED"
export PATH="$JAVA_HOME/bin:$PATH"
ok "Java configuré : $JAVA_HOME"
java -version

# Gradle exact version requested by the project.
GRADLE_VERSION="9.6.0"
if command -v gradle >/dev/null 2>&1 && gradle --version 2>/dev/null | grep -q "Gradle ${GRADLE_VERSION}"; then
  ok "Gradle ${GRADLE_VERSION} déjà installé — étape ignorée."
else
  info "Installation de Gradle ${GRADLE_VERSION}..."
  tmp="$(mktemp -d)"
  curl -fL --retry 5 --retry-all-errors --retry-delay 3 --connect-timeout 30 "https://services.gradle.org/distributions/gradle-${GRADLE_VERSION}-bin.zip" -o "$tmp/gradle.zip"
  unzip -q "$tmp/gradle.zip" -d /opt
  ln -sfn "/opt/gradle-${GRADLE_VERSION}/bin/gradle" /usr/local/bin/gradle
  rm -rf "$tmp"
  ok "Gradle ${GRADLE_VERSION} installé."
fi

# Android command-line tools and required SDK components.
SDK="/root/android-sdk"
mkdir -p "$SDK/cmdline-tools"
if [[ -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]]; then
  ok "Android command-line tools déjà installés — étape ignorée."
else
  info "Téléchargement des Android command-line tools officiels..."
  tmp="$(mktemp -d)"
  # Google's command-line tools package. If this revision is retired, update the URL to the current Linux package.
  curl -fL --retry 5 --retry-all-errors --retry-delay 3 --connect-timeout 30 "https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip" -o "$tmp/cmdline-tools.zip"
  mkdir -p "$tmp/extract"
  unzip -q "$tmp/cmdline-tools.zip" -d "$tmp/extract"
  rm -rf "$SDK/cmdline-tools/latest"
  mkdir -p "$SDK/cmdline-tools/latest"
  cp -a "$tmp/extract/cmdline-tools/." "$SDK/cmdline-tools/latest/"
  rm -rf "$tmp"
  ok "Android command-line tools installés."
fi
export ANDROID_HOME="$SDK"
export ANDROID_SDK_ROOT="$SDK"
export PATH="/usr/lib/android-sdk/platform-tools:$SDK/cmdline-tools/latest/bin:$SDK/platform-tools:$PATH"
if timeout 30 bash -c 'yes | sdkmanager --licenses >/dev/null 2>&1'; then
  ok "Vérification des licences Android terminée."
else
  info "AVERTISSEMENT : vérification des licences indisponible ou expirée ; poursuite du script."
fi

# DÉSIRÉ DIGITAL SERVICE — installation SDK avec gestion des versions disponibles
sdk_components=("platform-tools" "platforms;android-34" "platforms;android-35" "platforms;android-36" "build-tools;34.0.0" "build-tools;35.0.0" "build-tools;36.0.0")
for component in "${sdk_components[@]}"; do
  path="${component//;/\/}"
  if [[ -d "$SDK/$path" ]]; then
    ok "$component déjà présent — étape ignorée."
    continue
  fi

  info "Installation SDK : $component (délai maximal 300 secondes)..."
  if timeout 300 sdkmanager "$component"; then
    ok "$component installé."
  else
    fail "Impossible d'installer $component dans le délai prévu. Vérifie les dépôts Android."
    exit 1
  fi
done
# NDK/CMake are optional for projects that compile native code (for example some VPN engines).
if [[ "${DESIRE_INSTALL_NDK:-0}" == "1" ]]; then
  info "Tentative d'installation facultative du NDK et de CMake..."
  if sdkmanager "ndk;27.2.12479018" "cmake;3.22.1"; then
    ok "NDK et CMake installés."
  else
    info "AVERTISSEMENT : NDK/CMake indisponibles. L'installation continue sans ces composants."
    info "Vérifie la connexion et les manifestes Android si un projet en a besoin."
  fi
else
  info "NDK/CMake ignorés : composants facultatifs."
fi

# DESIRE_BUILD_COMMAND_INSTALL
cat > /usr/local/bin/desire-build <<'DESIRE_BUILD'
#!/usr/bin/env bash
set -Eeuo pipefail

TASK="${1:-assembleDebug}"

if [[ ! "$TASK" =~ ^[A-Za-z0-9:_-]+$ ]]; then
  echo "[ERREUR] Tâche Gradle invalide."
  exit 1
fi

if [[ ! -f settings.gradle && ! -f settings.gradle.kts ]]; then
  echo "[ERREUR] Place-toi à la racine du projet Android."
  exit 1
fi

if [[ -x ./gradlew ]]; then
  ./gradlew "$TASK" --no-daemon
else
  gradle "$TASK" --no-daemon
fi
DESIRE_BUILD
chmod 755 /usr/local/bin/desire-build

# Persistent environment for root shell and future sessions.
cat > /root/.bashrc.desire.tmp <<'EOF'
# DÉSIRÉ DIGITAL SERVICE — Android build environment
export JAVA_HOME="$(awk -F'"' '/^export JAVA_HOME=/{print $2; exit}' /etc/profile.d/desire-android.sh)"
export ANDROID_HOME="/root/android-sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$JAVA_HOME/bin:/usr/lib/android-sdk/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:/opt/gradle-9.6.0/bin:$PATH"
EOF
touch /root/.bashrc
if ! grep -q 'DÉSIRÉ DIGITAL SERVICE — Android build environment' /root/.bashrc; then
  cat /root/.bashrc.desire.tmp >> /root/.bashrc
fi
rm -f /root/.bashrc.desire.tmp

printf '\n%s--- VÉRIFICATIONS FINALES --- %s\n' "$P" "$Z"
java -version
gradle --version | sed -n '1,8p'
timeout 15 sdkmanager --version
if command -v adb >/dev/null 2>&1; then ok "ADB présent : $(command -v adb)"; else warn "ADB absent."; fi
if command -v fastboot >/dev/null 2>&1; then ok "Fastboot présent : $(command -v fastboot)"; else warn "Fastboot absent."; fi
ok "Environnement Android configuré."
warn "Le SDK et les outils téléchargés occupent plusieurs Go. Garde une connexion stable et assez d'espace libre."
warn "Les projets peuvent demander d'autres versions de SDK, NDK ou Build Tools selon leur configuration Gradle."
UBUNTU_SETUP
chmod 700 "$UBUNTU_SCRIPT"
ok "Programme Ubuntu préparé."

step "Installation et configuration des outils Android dans Ubuntu"
info "Cette étape télécharge plusieurs Go et peut durer longtemps. Ne ferme pas Termux."
if DESIRE_INSTALL_MODE="$INSTALL_MODE" proot-distro login ubuntu -- bash -lc "DESIRE_INSTALL_MODE='$INSTALL_MODE' bash '$UBUNTU_SCRIPT'"; then
  ok "Configuration Ubuntu terminée."
else
  fail "Configuration Ubuntu échouée."
  exit 1
fi

step "Vérification finale"
if proot-distro login ubuntu -- bash -lc 'source /etc/profile.d/desire-android.sh 2>/dev/null; java -version >/dev/null 2>&1 && gradle --version >/dev/null 2>&1 && test -x /root/android-sdk/cmdline-tools/latest/bin/sdkmanager && { [[ "$(dpkg --print-architecture)" != "arm64" ]] || { command -v adb >/dev/null 2>&1 && command -v fastboot >/dev/null 2>&1; }; }'; then
  ok "Java, Gradle et Android SDK sont détectés."
else
  fail "Certains outils n'ont pas pu être validés. Installation non confirmée."
  exit 1
fi


printf '\n%s============================================================%s\n' "$C_CYAN" "$C_RESET"
printf '%s INVENTAIRE FINAL — DÉSIRÉ DIGITAL SERVICE %s\n' "$C_CYAN" "$C_RESET"
printf 'Mode choisi : %s\n' "$INSTALL_MODE"

printf '\n--- TERMUX : PAQUETS DEMANDÉS ---\n'
for package in "${termux_packages[@]}"; do
  if dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q 'install ok installed'; then
    printf '[OK] %s\n' "$package"
  else
    printf '[ABSENT] %s\n' "$package"
  fi
done

printf '\n--- UBUNTU : OUTILS ET VERSIONS ---\n'
proot-distro login ubuntu -- bash -lc '
for c in git python3 gcc make cmake curl wget adb; do
  if command -v "$c" >/dev/null 2>&1; then
    printf "[OK] %-8s %s\n" "$c" "$(command -v "$c")"
  else
    printf "[ABSENT] %s\n" "$c"
  fi
done
printf "\nJava : "
java -version 2>&1 | head -n 1
printf "Gradle : "
gradle --version 2>/dev/null | grep -m1 "^Gradle "
printf "\nSDK Android :\n"
for d in /root/android-sdk/platforms/* /root/android-sdk/build-tools/* /root/android-sdk/ndk/* /root/android-sdk/cmake/*; do
  [ -d "$d" ] && printf "[OK] %s\n" "${d##*/}"
done
[ -x /root/android-sdk/cmdline-tools/latest/bin/sdkmanager ] && echo "[OK] sdkmanager présent"
command -v adb >/dev/null 2>&1 && echo "[OK] ADB présent"
command -v fastboot >/dev/null 2>&1 && echo "[OK] Fastboot présent"
[ -d /root/android-sdk/ndk ] && find /root/android-sdk/ndk -mindepth 1 -maxdepth 1 -type d -print -quit | grep -q . && echo "[OK] NDK présent" || echo "[INFO] NDK absent ou non installé"
'

printf '\n%s============================================================%s\n' "$C_CYAN" "$C_RESET"

printf '\n%s============================================================%s\n' "$C_GREEN" "$C_RESET"
printf '%s INSTALLATION DU SCRIPT TERMINÉE — DÉSIRÉ DIGITAL SERVICE %s\n' "$C_GREEN" "$C_RESET"
printf '%s APK BUILDER : environnement préparé %s\n' "$C_CYAN" "$C_RESET"
printf '%s CRÉÉ PAR DÉSIRÉ — DÉSIRÉ DIGITAL SERVICE %s\n' "$C_YELLOW" "$C_RESET"
printf '\n'
info "Pour ouvrir Ubuntu : proot-distro login ubuntu"
printf "\\n"
info "Temps réellement écoulé : $(format_duration "$((SECONDS - START_TIME))")"
info "Dans Ubuntu, va dans ton projet puis lance : gradle assembleDebug --no-daemon"
warn "Cette installation prépare l'environnement. Elle ne compile pas automatiquement ton application."
warn "Si Android affiche une demande d'accès au stockage, accepte-la. Sinon, active l'autorisation dans les paramètres Android."
