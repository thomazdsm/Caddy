#!/bin/bash

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configurações
NETWORK_NAME="caddy_network"
COMPOSE_FILE="docker-compose.yml"

# Função para exibir mensagens coloridas
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

# Função para criar a network
create_network() {
    if docker network ls | grep -q "$NETWORK_NAME"; then
        print_info "Network '$NETWORK_NAME' já existe"
    else
        print_info "Criando network '$NETWORK_NAME'..."
        if docker network create "$NETWORK_NAME"; then
            print_success "Network criada com sucesso"
        else
            print_error "Falha ao criar network"
            exit 1
        fi
    fi
}

# Função para remover a network
remove_network() {
    if docker network ls | grep -q "$NETWORK_NAME"; then
        print_info "Removendo network '$NETWORK_NAME'..."
        if docker network rm "$NETWORK_NAME" 2>/dev/null; then
            print_success "Network removida com sucesso"
        else
            print_warning "Não foi possível remover a network (pode estar em uso)"
        fi
    else
        print_info "Network '$NETWORK_NAME' não existe"
    fi
}

# Função para inicializar o serviço
init() {
    print_info "=== Inicializando Caddy Proxy ==="
    
    # Verificar se docker-compose.yml existe
    if [ ! -f "$COMPOSE_FILE" ]; then
        print_error "Arquivo $COMPOSE_FILE não encontrado"
        exit 1
    fi
    
    # Criar network
    create_network
    
    # Subir containers
    print_info "Iniciando containers..."
    if docker-compose up -d; then
        print_success "Containers iniciados com sucesso"
        print_info "Status dos containers:"
        docker-compose ps
    else
        print_error "Falha ao iniciar containers"
        exit 1
    fi
}

# Função para parar e remover tudo
down() {
    print_info "=== Parando Caddy Proxy ==="
    
    # Parar containers
    print_info "Parando containers..."
    if docker-compose down; then
        print_success "Containers parados com sucesso"
    else
        print_error "Falha ao parar containers"
        exit 1
    fi
    
    # Remover network
    remove_network
    
    print_success "Tudo foi removido com sucesso"
}

# Função para recarregar configuração do Caddy
reload() {
    print_info "=== Recarregando Configuração do Caddy ==="
    
    # Verificar se container está rodando
    if ! docker ps | grep -q "caddy"; then
        print_error "Container Caddy não está em execução"
        exit 1
    fi
    
    # Verificar se Caddyfile existe
    if [ ! -f "Caddyfile" ]; then
        print_error "Arquivo Caddyfile não encontrado"
        exit 1
    fi
    
    # Recarregar configuração
    print_info "Recarregando Caddyfile..."
    if docker exec caddy caddy reload --config /etc/caddy/Caddyfile; then
        print_success "Configuração recarregada com sucesso"
    else
        print_error "Falha ao recarregar configuração"
        exit 1
    fi
}

# Função para exibir logs
logs() {
    print_info "=== Logs do Caddy (Ctrl+C para sair) ==="
    docker-compose logs -f caddy
}

# Função para exibir status
status() {
    print_info "=== Status dos Containers ==="
    docker-compose ps
    
    echo ""
    print_info "=== Status da Network ==="
    if docker network ls | grep -q "$NETWORK_NAME"; then
        print_success "Network '$NETWORK_NAME' está ativa"
        echo ""
        print_info "Containers conectados:"
        docker network inspect "$NETWORK_NAME" --format '{{range .Containers}}  - {{.Name}}{{println}}{{end}}'
    else
        print_warning "Network '$NETWORK_NAME' não existe"
    fi
}

# Função para restart
restart() {
    print_info "=== Reiniciando Caddy Proxy ==="
    docker-compose restart
    print_success "Containers reiniciados"
}

# Função para exibir ajuda
show_help() {
    echo "Uso: ./caddy.sh [comando]"
    echo ""
    echo "Comandos disponíveis:"
    echo "  init       Cria a network e inicia os containers"
    echo "  down       Para os containers e remove a network"
    echo "  reload     Recarrega o Caddyfile sem derrubar o serviço"
    echo "  restart    Reinicia os containers"
    echo "  status     Exibe o status dos containers e da network"
    echo "  logs       Exibe os logs do Caddy em tempo real"
    echo "  help       Exibe esta mensagem de ajuda"
    echo ""
    echo "Exemplos:"
    echo "  ./caddy.sh init      # Primeira execução"
    echo "  ./caddy.sh reload    # Após alterar o Caddyfile"
    echo "  ./caddy.sh down      # Para remover tudo"
}

# Main
case "$1" in
    init)
        init
        ;;
    down)
        down
        ;;
    reload)
        reload
        ;;
    restart)
        restart
        ;;
    status)
        status
        ;;
    logs)
        logs
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        print_error "Comando inválido: $1"
        echo ""
        show_help
        exit 1
        ;;
esac