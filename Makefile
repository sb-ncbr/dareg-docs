# Documentation: local preview and deployment to the CERIT-SC Kubernetes platform.
#
#   make dev                 live preview at http://localhost:3000 (hot reload)
#   make build               production build of the site (catches MDX errors)
#   make deploy NAMESPACE=x  deploy the current pushed commit (Helm, mode=git)
#   make help                all targets
#
# Persistent settings (NAMESPACE, KUBE_CONTEXT, HOST, ...) can go into an untracked local.mk.

-include local.mk

# --- local preview -------------------------------------------------------------------------
CONTAINER_BIN ?= docker
FUMA_IMAGE    ?= cerit.io/docs/fuma:v16.17.1
PORT          ?= 3000
STARTPAGE     ?= /en/docs/overview
# Path prefix to build the site for, e.g. /docs (make serve BASE_PATH=/docs). Empty = root.
BASE_PATH     ?=

# --- deployment ----------------------------------------------------------------------------
CHART         := helm/ingest-docs
RELEASE       ?= ingest-docs
NAMESPACE     ?=
KUBE_CONTEXT  ?=
HOST          ?=
VALUES        ?=
REVISION      ?= $(shell git rev-parse HEAD 2>/dev/null)
# Prebuilt image (mode=image), e.g. cerit.io/<harbor-project>/ingest-docs
IMAGE         ?=
TAG           ?= $(shell git rev-parse --short HEAD 2>/dev/null)

HELM    := helm $(if $(KUBE_CONTEXT),--kube-context $(KUBE_CONTEXT)) --namespace $(NAMESPACE)
KUBECTL := kubectl $(if $(KUBE_CONTEXT),--context $(KUBE_CONTEXT)) --namespace $(NAMESPACE)
SELECTOR := app.kubernetes.io/instance=$(RELEASE)
HELM_VALUES := $(if $(VALUES),-f $(VALUES)) $(if $(HOST),--set host=$(HOST))

TTY := $(shell [ -t 0 ] && echo -it || echo -i)

# Content is bind-mounted for hot reload. Components are copied over the framework's ones
# (a directory mount would hide framework components the site still needs). The framework
# files this repository overrides (base-path support) are mounted one by one.
OVERRIDES := next.config.mjs app/[lang]/layout.tsx app/[lang]/docs/layout.tsx lib/shared.ts
RUN_FUMA = $(CONTAINER_BIN) run $(TTY) --rm \
	-p $(PORT):3000 \
	-v "$(CURDIR)/content/docs:/opt/fumadocs/content/docs" \
	-v "$(CURDIR)/public:/opt/fumadocs/public" \
	-v "$(CURDIR)/components:/tmp/components-local:ro" \
	$(foreach f,$(OVERRIDES),-v "$(CURDIR)/$(f):/opt/fumadocs/$(f):ro") \
	-e STARTPAGE=$(STARTPAGE) \
	$(if $(BASE_PATH),-e BASE_PATH=$(BASE_PATH)) \
	-e NEXT_TELEMETRY_DISABLED=1 \
	-e AUTH_TRUST_HOST=true \
	$(FUMA_IMAGE) bash -c 'cp -rf /tmp/components-local/. /opt/fumadocs/components/ && $(1)'

.DEFAULT_GOAL := help
.PHONY: help dev preview build serve pull lint template deploy deploy-image image push \
        restart status logs url uninstall check-namespace check-pushed check-image

help: ## Show this help
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

## ---------------------------------------------------------------------------------------- ##

dev: ## Live preview with hot reload on http://localhost:3000 (PORT=...)
	@echo ">> http://localhost:$(PORT)$(BASE_PATH)$(STARTPAGE)"
	$(call RUN_FUMA,pnpm dev)

preview: dev ## Alias for dev

build: ## Production build of the site in the framework container (validates all pages)
	$(call RUN_FUMA,pnpm build)

serve: ## Production build + server on localhost (what the cluster runs)
	@echo ">> http://localhost:$(PORT)$(BASE_PATH)$(STARTPAGE) once the build finishes"
	$(call RUN_FUMA,pnpm build && pnpm start)

pull: ## Pull the framework image
	$(CONTAINER_BIN) pull $(FUMA_IMAGE)

## ---------------------------------------------------------------------------------------- ##

lint: ## Lint the Helm chart
	helm lint $(CHART)
	helm lint $(CHART) --set mode=image --set image.repository=example.org/docs --set image.tag=test

template: ## Render the Helm manifests (mode=git) to stdout
	@helm template $(RELEASE) $(CHART) --set-string content.revision=$(REVISION) $(HELM_VALUES)

deploy: check-namespace check-pushed ## Deploy the current commit (mode=git: the pod clones and builds it)
	$(HELM) upgrade --install $(RELEASE) $(CHART) \
		--set mode=git \
		--set-string content.revision=$(REVISION) \
		$(HELM_VALUES)
	@echo ">> Rolling out $(REVISION); the new pod builds the site before it becomes Ready."
	@echo ">> Follow it with: make logs"

image: ## Build the prebuilt site image (mode=image) as IMAGE:TAG
	@$(MAKE) --no-print-directory check-image
	$(CONTAINER_BIN) build \
		--build-arg FUMA_IMAGE=$(FUMA_IMAGE) \
		--build-arg STARTPAGE=$(STARTPAGE) \
		$(if $(BASE_PATH),--build-arg BASE_PATH=$(BASE_PATH)) \
		$(if $(HOST),--build-arg HOST=$(HOST)) \
		-t $(IMAGE):$(TAG) .

push: ## Push IMAGE:TAG to the registry
	@$(MAKE) --no-print-directory check-image
	$(CONTAINER_BIN) push $(IMAGE):$(TAG)

deploy-image: check-namespace ## Deploy the prebuilt IMAGE:TAG (mode=image)
	@$(MAKE) --no-print-directory check-image
	$(HELM) upgrade --install $(RELEASE) $(CHART) \
		--set mode=image \
		--set image.repository=$(IMAGE) \
		--set-string image.tag=$(TAG) \
		--set startPage=$(STARTPAGE) \
		$(HELM_VALUES)

restart: check-namespace ## Restart the pod (mode=git: rebuilds from the deployed revision)
	$(KUBECTL) rollout restart deployment -l $(SELECTOR)

status: check-namespace ## Show release, pods and routes
	$(HELM) status $(RELEASE)
	$(KUBECTL) get deploy,pods,svc,httproute,ingress -l $(SELECTOR)

logs: check-namespace ## Follow the pod logs (build output in mode=git)
	$(KUBECTL) logs -f --tail=200 -l $(SELECTOR)

url: check-namespace ## Print the public URL of the deployed release
	@$(HELM) get notes $(RELEASE) | grep -m1 -o 'https://[^ ]*'

uninstall: check-namespace ## Remove the release from the cluster
	$(HELM) uninstall $(RELEASE)

## ---------------------------------------------------------------------------------------- ##

check-namespace:
	@test -n "$(NAMESPACE)" || { echo "NAMESPACE is not set (make $(MAKECMDGOALS) NAMESPACE=<your-namespace>, or put it in local.mk)"; exit 1; }

check-pushed:
	@git diff --quiet HEAD -- || echo "!! Uncommitted changes are NOT deployed: the cluster builds commit $(REVISION) from git."
	@git fetch --quiet origin
	@test -n "$$(git branch -r --contains $(REVISION))" || { echo "Commit $(REVISION) is not pushed; the cluster cannot fetch it. Run git push first."; exit 1; }

check-image:
	@test -n "$(IMAGE)" || { echo "IMAGE is not set (e.g. IMAGE=cerit.io/<harbor-project>/ingest-docs)"; exit 1; }
