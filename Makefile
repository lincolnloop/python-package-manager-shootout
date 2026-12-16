SHELL=/bin/bash -eu -o pipefail


requirements.txt:
	curl -sL $@ https://raw.githubusercontent.com/getsentry/sentry/51281a6abd8ff4a93d2cebc04e1d5fc7aa9c4c11/requirements-base.txt | grep -v -- --index-url > $@
	# sentry-protos pins protobuf<6 while google-cloud-* releases since
	# 2026-06-25 require protobuf>=6.33.5; without an explicit bound the
	# backtracking resolvers (pip, pdm) churn for ~90 minutes per lock.
	echo "protobuf<6" >> $@

.github/workflows/benchmark.yml: Makefile bin/build_workflow.sh templates/workflow_start.yml templates/workflow_tool.yml templates/workflow_end.yml
	./bin/build_workflow.sh > $@

.PHONY: github-workflow
github-workflow: .github/workflows/benchmark.yml

# random package to benchmark adding a new dependency
PACKAGE := goodconf

.PHONY: pip-clean
pip-clean:
	rm -rf ~/.cache/pip

TOOLS := poetry
.PHONY: poetry-tooling poetry-import poetry-clean-cache poetry-clean-venv poetry-clean-lock poetry-lock poetry-install poetry-add-package poetry-version
poetry-tooling:
	pipx install --python python poetry
	poetry config virtualenvs.in-project true
poetry-import:
	cd poetry; poetry add $$(sed -e 's/#.*//' -e '/^$$/ d' < ../requirements.txt)
poetry-clean-cache: pip-clean
	rm -rf ~/.cache/pypoetry
poetry-clean-venv:
	cd poetry; poetry env remove --all || true
poetry-clean-lock:
	rm -f poetry/poetry.lock
poetry-lock:
	cd poetry; poetry lock
poetry-install:
	cd poetry; poetry install
poetry-update:
	cd poetry; poetry update
poetry-add-package:
	cd poetry; poetry add $(PACKAGE)
poetry-version:
	@poetry --version | awk '{print $$3}' | tr -d ')'

TOOLS := "$(TOOLS) pdm"
.PHONY: pdm-tooling pdm-import pdm-clean-cache pdm-clean-venv pdm-clean-lock pdm-lock pdm-install pdm-add-package pdm-version
pdm-tooling:
	curl -sSL https://raw.githubusercontent.com/pdm-project/pdm/main/install-pdm.py | python -
pdm-import:
	cd pdm; pdm import -f requirements ../requirements.txt
pdm-clean-cache: pip-clean
	rm -rf ~/.cache/pdm
pdm-clean-venv:
	rm -rf pdm/.venv pdm/__pypackages__
	mkdir -p pdm/__pypackages__
pdm-clean-lock:
	rm -f pdm/pdm.lock
pdm-lock:
	cd pdm; pdm lock
pdm-install:
	cd pdm; pdm install
pdm-update:
	cd pdm; pdm update
pdm-add-package:
	cd pdm; pdm add $(PACKAGE)
pdm-version:
	@pdm --version | awk '{print $$3}'

TOOLS := "$(TOOLS) pdm-uv"
.PHONY: pdm-uv-tooling pdm-uv-import pdm-uv-clean-cache pdm-uv-clean-venv pdm-uv-clean-lock pdm-uv-lock pdm-uv-install pdm-uv-add-package pdm-uv-version
pdm-uv-tooling:
	pipx install --python python pdm
	pipx install --python python uv
	pdm config use_uv true
	pdm config python.use_venv True
pdm-uv-import:
	cd pdm-uv; pdm import -f requirements ../requirements.txt
pdm-uv-clean-cache: pip-clean
	rm -rf ~/.cache/pdm
	rm -rf ~/.cache/uv
pdm-uv-clean-venv:
	rm -rf pdm/.venv pdm/__pypackages__
pdm-uv-clean-lock:
	rm -f pdm/pdm.lock
pdm-uv-lock:
	cd pdm-uv; pdm lock
pdm-uv-install:
	cd pdm-uv; pdm install
pdm-uv-update:
	cd pdm-uv; pdm update
pdm-uv-add-package:
	cd pdm-uv; pdm add $(PACKAGE)
pdm-uv-version:
	@echo "pdm$$(pdm --version | awk '{print $$3}')-uv$$(uv --version | awk '{print $$2}')"

TOOLS := "$(TOOLS) pipenv"
.PHONY: pipenv-tooling pipenv-import pipenv-clean-cache pipenv-clean-venv pipenv-clean-lock pipenv-lock pipenv-install pipenv-add-package pipenv-version
pipenv-tooling:
	pip install --user pipenv
pipenv-import:
	cd pipenv; pipenv install -r ../requirements.txt
pipenv-clean-cache: pip-clean
	rm -rf ~/.cache/pipenv
pipenv-clean-venv:
	cd pipenv; rm -rf $$(pipenv --venv || echo "./does-not-exist")
pipenv-clean-lock:
	rm -f pipenv/Pipfile.lock
pipenv-lock:
	cd pipenv; pipenv lock
pipenv-install:
	cd pipenv; pipenv sync
pipenv-update:
	cd pipenv; pipenv update
pipenv-add-package:
	cd pipenv; pipenv install $(PACKAGE)
pipenv-version:
	@pipenv --version | awk '{print $$3}'

TOOLS := "$(TOOLS) pipenv-pure-python"
.PHONY: pipenv-pure-python-tooling pipenv-pure-python-import pipenv-pure-python-clean-cache pipenv-pure-python-clean-venv pipenv-pure-python-clean-lock pipenv-pure-python-lock pipenv-pure-python-install pipenv-pure-python-add-package pipenv-pure-python-version
# Same as pipenv, but the committed Pipfile sets `[pipenv] resolver_backend =
# "pure-python"`, pipenv's in-tree resolver
# (https://pipenv.pypa.io/en/latest/resolver_backends.html#the-pure-python-backend).
# Installation still goes through pip.
pipenv-pure-python-tooling:
	pip install --user pipenv
pipenv-pure-python-import:
	cd pipenv-pure-python; pipenv install -r ../requirements.txt
pipenv-pure-python-clean-cache: pip-clean
	rm -rf ~/.cache/pipenv
pipenv-pure-python-clean-venv:
	cd pipenv-pure-python; rm -rf $$(pipenv --venv || echo "./does-not-exist")
pipenv-pure-python-clean-lock:
	rm -f pipenv-pure-python/Pipfile.lock
pipenv-pure-python-lock:
	cd pipenv-pure-python; pipenv lock
pipenv-pure-python-install:
	cd pipenv-pure-python; pipenv sync
pipenv-pure-python-update:
	cd pipenv-pure-python; pipenv update
pipenv-pure-python-add-package:
	cd pipenv-pure-python; pipenv install $(PACKAGE)
pipenv-pure-python-version:
	@pipenv --version | awk '{print $$3}'


TOOLS := "$(TOOLS) pip-tools"
.PHONY: pip-tools-tooling pip-tools-import pip-tools-clean-cache pip-tools-clean-venv pip-tools-clean-lock pip-tools-lock pip-tools-install pip-tools-add-package pip-tools-version
pip-tools-tooling:
	pip install --user pip-tools 'pip<25.1'
pip-tools-import:
	cat requirements.txt
pip-tools-clean-cache: pip-clean
	rm -rf ~/.cache/pip-tools
pip-tools-clean-venv:
	rm -rf pip-tools/.venv
pip-tools-clean-lock:
	rm -f pip-tools/requirements.txt
pip-tools-lock:
	pip-compile --generate-hashes --resolver=backtracking --output-file=pip-tools/requirements.txt requirements.txt
pip-tools-install:
	test -f pip-tools/.venv/bin/python || python -m venv --upgrade-deps pip-tools/.venv
	test -f pip-tools/.venv/bin/wheel || ./pip-tools/.venv/bin/python -m pip install -U wheel
	pip-sync --python-executable=./pip-tools/.venv/bin/python --pip-args '--no-deps' pip-tools/requirements.txt
pip-tools-update:
	pip-compile --generate-hashes --resolver=backtracking --output-file=pip-tools/requirements.txt requirements.txt
	pip-sync --python-executable=./pip-tools/.venv/bin/python --pip-args '--no-deps' pip-tools/requirements.txt
pip-tools-add-package:
	echo $(PACKAGE) >> requirements.txt
	$(MAKE) pip-tools-lock pip-tools-install
pip-tools-version:
	@pip-compile --version | awk '{print $$3}'

TOOLS := "$(TOOLS) uv"
.PHONY: uv-tooling uv-import uv-clean-cache uv-clean-venv uv-clean-lock uv-lock uv-install uv-add-package uv-version
uv-tooling:
	pip install --user uv
uv-import:
	cd uv; uv add --frozen -r ../requirements.txt
uv-clean-cache:
	rm -rf ~/.cache/uv
uv-clean-venv:
	rm -rf uv/.venv
uv-clean-lock:
	rm -f uv/uv.lock
uv-lock:
	cd uv; uv lock
uv-install:
	cd uv; uv sync
uv-update:
	cd uv; uv sync --upgrade
uv-add-package:
	cd uv; uv add $(PACKAGE)
uv-version:
	@uv --version | awk '{print $$2}'

TOOLS := "$(TOOLS) pixi"
PIXI_PATH := "$(HOME)/.pixi/bin/pixi"
.PHONY: pixi-tooling pixi-import pixi-clean-cache pixi-clean-venv pixi-clean-lock pixi-lock pixi-install pixi-update pixi-add-package pixi-version
pixi-tooling:
	curl -fsSL https://pixi.sh/install.sh | sh
pixi-import:
	cd pixi; $(PIXI_PATH) add --pypi $$(sed -e 's/#.*//' -e '/^$$/ d' < ../requirements.txt) --frozen
pixi-clean-cache: pip-clean
	$(PIXI_PATH) clean cache --yes
	rm -rf ~/.cache/uv
pixi-clean-venv:
	cd pixi; rm -rf .pixi/envs
pixi-clean-lock:
	cd pixi; rm -f pixi.lock
pixi-lock:
	cd pixi; $(PIXI_PATH) lock
pixi-install:
	cd pixi; $(PIXI_PATH) install
pixi-update:
	cd pixi; $(PIXI_PATH) upgrade
pixi-add-package:
	cd pixi; $(PIXI_PATH) add --pypi $(PACKAGE)
pixi-version:
	@$(PIXI_PATH) --version | awk '{print $$2}'

.PHONY: tools
tools:
	@echo $(TOOLS)
