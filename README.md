# Delivery · GitOps com Argo CD e Helm

Pipeline de entrega para dois ambientes Kubernetes. O Git guarda a configuração desejada. A integração contínua valida o chart e as aplicações do Argo CD definem quando reconciliar cada ambiente.

```mermaid
flowchart LR
    C[Alteração no Git] --> V[Helm e Kubeconform]
    C --> D[Argo CD dev]
    C --> P[Argo CD prod]
    D --> A[Sincronização automática]
    P --> R[Revisão do diff]
    R --> M[Sincronização manual]
```

## Regras de promoção

| Ambiente | Namespace | Capacidade | Política |
| --- | --- | --- | --- |
| Desenvolvimento | `delivery-dev` | 2 réplicas | Atualização automática, correção de divergências e remoção de recursos excluídos do Git |
| Produção de exemplo | `delivery-prod` | 3 a 9 réplicas | Sincronização manual. HPA com alvo de 65% de CPU |

O Deployment omite `replicas` quando o HPA está ativo. A atualização gradual permite um Pod extra e nenhuma indisponibilidade planejada. O orçamento de interrupções voluntárias preserva ao menos uma réplica em dev e duas em prod.

Ambos os aplicativos seguem a `main`. A validação roda separadamente da reconciliação. Para promoção controlada, aprove primeiro a alteração em desenvolvimento, confira a revisão exata e o diff de produção antes da sincronização. Para voltar, reverta o commit no Git e sincronize novamente. Alterações locais no cluster de desenvolvimento podem ser desfeitas pelo Argo CD.

## Rodar sem cluster

Com Helm 3.18.6, Kubeconform 0.7.0 e acesso ao catálogo de esquemas, execute os comandos na raiz.

```bash
bash verify.sh
helm template delivery-prod chart -f env/prod.yaml
```

O script valida os manifestos Kubernetes 1.32 e testa a recusa de imagens sem versão, `latest`, réplicas insuficientes, máximo do HPA incoerente e ambiente desconhecido. Consulte o [resultado local](docs/validation.txt) e o [workflow](.github/workflows/validate.yml).

O exemplo usa Nginx sem privilégios. Para testar o projeto [vault-dice](https://github.com/demetriusvasconcelosdev/vault-dice), carregue a imagem `vault-dice:1.0.0` nos nós locais e use `helm template dados chart -f env/vault-local.yaml`. Essa variante funciona sem contador Redis.

## Instalação opcional

Em um cluster de laboratório com Argo CD no namespace `argocd`, Metrics Server e acesso de leitura ao repositório, revise [dev](argocd/dev.yaml) e [prod](argocd/prod.yaml). Os comandos seguintes criam as aplicações. A primeira inicia reconciliação automática.

```bash
kubectl apply -f argocd/dev.yaml
kubectl apply -f argocd/prod.yaml
argocd app diff delivery-prod
argocd app sync delivery-prod
```

A validação local cobre os recursos renderizados pelo Helm e a inicialização da imagem Nginx. A reconciliação e o autoscaling exigem cluster. O pipeline de CI não recebe credenciais de implantação.

## Organização da política de entrega

O [contrato de valores](chart/values.schema.json) verifica os tipos, o ambiente, a porta, o usuário sem privilégios, a sonda e a CPU. As [regras do chart](chart/templates/_policy.tpl) cruzam a capacidade mínima com o ambiente e o teto de escala. Também rejeitam imagens sem versão e a tag `latest`. A renderização separa [implantação](chart/templates/deployment.yaml), [acesso](chart/templates/service.yaml) e [disponibilidade](chart/templates/availability.yaml).

O Argo CD escolhe as entradas de cada ambiente. O script [verify.sh](verify.sh) valida os recursos gerados e testa dez entradas inválidas. Em produção, verifica também se o HPA controla a escala sem um campo de réplicas concorrente no Deployment.
