.PHONY: content validate-content import-msc test app api bot build-apk

CATALOG ?= ../content/msc/catalog.json

content:
	cd content_cli && PYTHONPATH=src python3 -m songbook_cli.cli build \
		--catalog $(CATALOG) --out ../app/assets/seed \
		--audio-out ../app/assets/audio --pack-id texts-ru-demo \
		--model ../app/assets/models/rubert-tiny2-int8.onnx \
		--vocab ../app/assets/models/vocab.txt

validate-content:
	cd content_cli && PYTHONPATH=src python3 -m songbook_cli.cli validate \
		--catalog $(CATALOG)

import-msc:
	cd content_cli && PYTHONPATH=src python3 -m songbook_cli.cli import-msc \
		--out-catalog ../content/msc/catalog.json \
		--sheets ../app/assets/sheets \
		--cache ../content/msc/cache \
		--demo-catalog ../content/demo/catalog.json

test:
	cd app && flutter analyze && flutter test

app:
	cd app && flutter run

build-apk:
	cd app && flutter build apk --debug

api:
	cd backend/workers && npm run dev

bot:
	cd backend/bot && npm run dev
