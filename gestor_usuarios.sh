#!/bin/bash
# Gestor de Usuarios - Linux Básico
# Funciones: crear, bloquear, desbloquear, asignar permisos, generar reportes.

# Configuración
LOG_FILE="/var/log/gestor_usuarios.log"
REPORT_DIR="/var/reportes_usuarios"
EMAIL_ADMIN="admin@empresa.com"

# Crear directorios si no existen
mkdir -p "$REPORT_DIR"
touch "$LOG_FILE"

# Función de logging
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Crear usuario
crear_usuario() {
    if id "$1" &>/dev/null; then
        log "Error: Usuario $1 ya existe"
        return 1
    fi

    # Solicitar contraseña al usuario en un bucle hasta que sea válida
    while true; do
        read -sp "Ingrese una contraseña segura para $1: " password
        echo

        # Validar la contraseña
        if [[ ${#password} -ge 8 && "$password" =~ [A-Z] && "$password" =~ [a-z] && "$password" =~ [0-9] && "$password" =~ [\@\#\$\%\^\&\*\(\)\_\+\!] ]]; then
            break
        else
            echo "Error: La contraseña debe tener al menos 8 caracteres, incluir mayúsculas, minúsculas, números y caracteres especiales."
        fi
    done

    useradd -m -s /bin/bash "$1"
    echo "$1:$password" | chpasswd
    log "Usuario creado: $1"
}
# Bloquear usuario
bloquear_usuario() {
    if ! id "$1" &>/dev/null; then
        log "Error: Usuario $1 no existe"
        return 1
    fi
    
    usermod -L "$1"
    chage -E0 "$1"
    log "Usuario bloqueado: $1"
}

# Desbloquear usuario
desbloquear_usuario() {
    if ! id "$1" &>/dev/null; then
        log "Error: Usuario $1 no existe"
        return 1
    fi
    
    usermod -U "$1"
    chage -E -1 "$1"
    log "Usuario desbloqueado: $1"
}

# Asignar permisos
asignar_permisos() {
    if ! id "$1" &>/dev/null; then
        log "Error: Usuario $1 no existe"
        return 1
    fi
    
    case "$2" in
        admin)
            usermod -aG sudo "$1"
            echo "$1 ALL=(ALL:ALL) ALL" >> /etc/sudoers.d/permisos_admin
            log "Permisos ADMIN asignados a $1"
            ;;
        basico)
            deluser "$1" sudo &>/dev/null
            rm -f "/etc/sudoers.d/permisos_$1"
            log "Permisos BÁSICOS asignados a $1"
            ;;
        *)
            log "Error: Nivel de permiso inválido (admin/basico)"
            return 1
    esac
}

# Generar reporte
generar_reporte() {
    local reporte="$REPORT_DIR/reporte_$(date +%F).txt"
    echo "=== REPORTE DE USUARIOS ===" > "$reporte"
    echo "Fecha: $(date)" >> "$reporte"
    echo "-----------------------------" >> "$reporte"
    echo "Usuarios del sistema:" >> "$reporte"
    getent passwd | awk -F: '$3 >= 1000 {print $1}' | sort >> "$reporte"
    
    echo "-----------------------------" >> "$reporte"
    echo "Usuarios bloqueados:" >> "$reporte"
    getent shadow | awk -F: '$2 ~ /^!/ {print $1}' >> "$reporte"
    
    log "Reporte generado: $reporte"
}

# Menú principal
menu() {
    clear
    echo "================================="
    echo " GESTOR DE USUARIOS - LINUX"
    echo "================================="
    echo "1) Crear usuario"
    echo "2) Bloquear usuario"
    echo "3) Desbloquear usuario"
    echo "4) Asignar permisos"
    echo "5) Generar reporte"
    echo "6) Salir"
    echo "================================="
    
    read -p "Seleccione una opción [1-6]: " opcion
    
    case $opcion in
        1) 
            read -p "Nombre de usuario: " username
            crear_usuario "$username"
            ;;
        2) 
            read -p "Nombre de usuario: " username
            bloquear_usuario "$username"
            ;;
        3) 
            read -p "Nombre de usuario: " username
            desbloquear_usuario "$username"
            ;;
        4) 
            read -p "Nombre de usuario: " username
            read -p "Nivel de permisos (admin/basico): " permisos
            asignar_permisos "$username" "$permisos"
            ;;
        5) 
            generar_reporte
            ;;
        6) 
            exit 0
            ;;
        *) 
            echo "Opción inválida"
    esac
    
    read -p "Presione Enter para continuar..."
    menu
}

# Iniciar menú
if [ "$(id -u)" -ne 0 ]; then
    echo "Este script debe ejecutarse como root"
    exit 1
fi

menu
