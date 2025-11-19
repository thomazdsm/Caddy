# Caddy Reverse Proxy

Proxy reverso com Caddy para gerenciar múltiplos serviços com HTTPS automático.

## 📋 Pré-requisitos

- Docker instalado
- Docker Compose instalado
- Portas 80 e 443 disponíveis

## 🚀 Início Rápido

### 1. Clone ou configure o projeto

```bash
# Se ainda não tiver os arquivos
git clone https://github.com/thomazdsm/Caddy.git
```

### 2. Estrutura do projeto

```
caddy-proxy/
├── caddy.sh              # Script de gerenciamento
├── docker-compose.yml    # Configuração do Docker
├── Caddyfile            # Configuração do Caddy
└── README.md            # Este arquivo
```

### 3. Torne o script executável

```bash
chmod +x caddy.sh
```

### 4. Inicialize o serviço

```bash
./caddy.sh init
```

Pronto! O Caddy está rodando nas portas 80 e 443.

## 📖 Comandos Disponíveis

| Comando | Descrição |
|---------|-----------|
| `./caddy.sh init` | Cria a network e inicia os containers |
| `./caddy.sh down` | Para os containers e remove a network |
| `./caddy.sh reload` | Recarrega o Caddyfile sem downtime |
| `./caddy.sh restart` | Reinicia os containers |
| `./caddy.sh status` | Exibe status dos containers e network |
| `./caddy.sh logs` | Exibe logs em tempo real |
| `./caddy.sh help` | Mostra ajuda dos comandos |

## 🔧 Configuração

### Caddyfile

Edite o arquivo `Caddyfile` para adicionar seus domínios e serviços:

```caddyfile
# Exemplo básico
example.com {
    reverse_proxy app:3000
}

# Com HTTPS automático
api.example.com {
    reverse_proxy backend:8080
}

# Múltiplas rotas
dashboard.example.com {
    reverse_proxy /api/* api-service:5000
    reverse_proxy /* frontend:80
}
```

Após editar, recarregue a configuração:

```bash
./caddy.sh reload
```

### docker-compose.yml

O arquivo já está configurado com:
- Restart automático
- Volumes persistentes para certificados
- Network externa `caddy_network`

## 🌐 Adicionando Novos Serviços

### 1. Configure o serviço no docker-compose

No `docker-compose.yml` do seu serviço, adicione a network:

```yaml
version: '3.8'

services:
  meu-app:
    image: minha-imagem
    container_name: meu-app
    networks:
      - caddy_network

networks:
  caddy_network:
    external: true
```

### 2. Adicione a configuração no Caddyfile

```caddyfile
meuapp.example.com {
    reverse_proxy meu-app:porta
}
```

### 3. Recarregue o Caddy

```bash
./caddy.sh reload
```

## 🔍 Monitoramento

### Ver logs em tempo real

```bash
./caddy.sh logs
```

### Verificar status

```bash
./caddy.sh status
```

Isso mostrará:
- Status dos containers
- Network ativa
- Containers conectados à network

### Ver containers na network

```bash
docker network inspect caddy_network
```

## 🛠️ Troubleshooting

### Container não inicia

```bash
# Verificar logs
./caddy.sh logs

# Verificar status
./caddy.sh status

# Tentar reiniciar
./caddy.sh restart
```

### Erro ao recarregar Caddyfile

```bash
# Verificar sintaxe do Caddyfile
docker exec caddy caddy validate --config /etc/caddy/Caddyfile

# Se tiver erro, corrija e tente novamente
./caddy.sh reload
```

### Network já existe

Se aparecer erro de network já existente:

```bash
# Remover network antiga
docker network rm caddy_network

# Reinicializar
./caddy.sh init
```

### Portas 80/443 em uso

```bash
# Verificar o que está usando as portas
sudo lsof -i :80
sudo lsof -i :443

# Parar o serviço conflitante
sudo systemctl stop apache2  # ou nginx, ou outro
```

## 🔐 HTTPS Automático

O Caddy gerencia automaticamente os certificados SSL via Let's Encrypt:

- ✅ Renovação automática de certificados
- ✅ Redirecionamento HTTP → HTTPS
- ✅ OCSP Stapling
- ✅ HTTP/2 habilitado

### Requisitos para HTTPS funcionar

1. Domínio apontando para o servidor (DNS configurado)
2. Portas 80 e 443 acessíveis publicamente
3. Domínio válido no Caddyfile

### Desenvolvimento local (sem HTTPS)

Para testar localmente sem domínio:

```caddyfile
:80 {
    reverse_proxy app:3000
}
```

Ou use `localhost`:

```caddyfile
localhost {
    reverse_proxy app:3000
}
```

## 📁 Volumes e Dados Persistentes

O Caddy mantém dados persistentes em volumes Docker:

- `caddy_data`: Certificados SSL e dados da aplicação
- `caddy_config`: Configuração interna do Caddy

Para backup dos certificados:

```bash
docker run --rm -v caddy_data:/data -v $(pwd):/backup \
  alpine tar czf /backup/caddy-data-backup.tar.gz /data
```

## 🔄 Workflow Recomendado

### Desenvolvimento

```bash
# Iniciar
./caddy.sh init

# Editar Caddyfile conforme necessário
nano Caddyfile

# Recarregar após mudanças
./caddy.sh reload

# Verificar logs
./caddy.sh logs
```

### Produção

```bash
# Iniciar
./caddy.sh init

# Monitorar
./caddy.sh status

# Verificar logs periodicamente
./caddy.sh logs
```

### Manutenção

```bash
# Atualizar imagem do Caddy
docker-compose pull
./caddy.sh restart

# Backup de certificados (recomendado antes de updates)
docker run --rm -v caddy_data:/data -v $(pwd):/backup \
  alpine tar czf /backup/caddy-backup-$(date +%Y%m%d).tar.gz /data
```

## ⚙️ Configurações Avançadas

### Headers de Segurança

```caddyfile
example.com {
    header {
        # Segurança
        Strict-Transport-Security "max-age=31536000; includeSubDomains; preload"
        X-Content-Type-Options "nosniff"
        X-Frame-Options "DENY"
        X-XSS-Protection "1; mode=block"
        Referrer-Policy "strict-origin-when-cross-origin"
    }
    reverse_proxy app:3000
}
```

### Rate Limiting

```caddyfile
example.com {
    @limited {
        path /api/*
    }
    rate_limit @limited {
        rate 100r/m
    }
    reverse_proxy app:3000
}
```

### Load Balancing

```caddyfile
example.com {
    reverse_proxy app1:3000 app2:3000 app3:3000 {
        lb_policy round_robin
        health_check /health
    }
}
```

## 🆘 Suporte

### Documentação Oficial

- [Caddy Documentation](https://caddyserver.com/docs/)
- [Caddyfile Tutorial](https://caddyserver.com/docs/caddyfile-tutorial)
- [Docker Hub - Caddy](https://hub.docker.com/_/caddy)

### Comandos Úteis

```bash
# Acessar shell do container
docker exec -it caddy sh

# Validar Caddyfile
docker exec caddy caddy validate --config /etc/caddy/Caddyfile

# Ver configuração atual do Caddy
docker exec caddy caddy config --config /etc/caddy/Caddyfile

# Listar certificados
docker exec caddy caddy list-certificates
```

## 📝 Licença

Este projeto é fornecido como está, para uso livre.

---

**Dica**: Execute `./caddy.sh help` a qualquer momento para ver a lista de comandos disponíveis.