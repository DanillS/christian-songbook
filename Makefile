.PHONY: content test app api bot build-apk

content:
	cd content_cli && PYTHONPATH=src python3 -m songbook_cli.cli build \
		--catalog ../content/demo/catalog.json --out ../app/assets/seed \
		--audio-out ../app/assets/audio --pack-id texts-ru-demo \
		--model ../app/assets/models/rubert-tiny2-int8.onnx \
		--vocab ../app/assets/models/vocab.txt

validate-content:
	cd content_cli && PYTHONPATH=src python3 -m songbook_cli.cli validate \
		--catalog ../content/demo/catalog.json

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
