CHAPTERS := 01-first-state-file 02-codify-your-platform 03-modules-and-tests 04-state-like-a-team 05-healthcare-workload

.PHONY: help lint test chapter tutorial down

help:
	@echo "make lint       fmt check, validate and tflint for every chapter"
	@echo "make test       unit tests for the tenant module (no cluster needed)"
	@echo "make chapter N=02   run one chapter's commands as written"
	@echo "make tutorial   run Part 1 end to end, as CI does"
	@echo "make down       destroy everything Part 1 created"

lint:
	terraform fmt -check -recursive
	@for d in chapters/0[1-5]-*/ modules/*/; do \
	  echo "== $$d"; \
	  terraform -chdir=$$d init -backend=false -input=false >/dev/null && \
	  terraform -chdir=$$d validate || exit 1; \
	  (cd $$d && tflint --config=$(CURDIR)/.tflint.hcl) || exit 1; \
	done

test:
	terraform -chdir=modules/tenant init -input=false >/dev/null
	terraform -chdir=modules/tenant test

chapter:
	./scripts/run-chapter.sh chapters/$(N)*

tutorial:
	@for c in $(CHAPTERS); do ./scripts/run-chapter.sh chapters/$$c || exit 1; done

down:
	-terraform -chdir=chapters/05-healthcare-workload init -input=false >/dev/null
	-terraform -chdir=chapters/05-healthcare-workload destroy -auto-approve
	-terraform -chdir=chapters/01-first-state-file destroy -auto-approve
	-docker rm -f tf-state-pg
