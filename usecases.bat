@echo off
setlocal enabledelayedexpansion

REM ============================================================
REM  Настройки. Замените API_SERVICE на реальное имя сервиса.
REM  Посмотреть: docker compose ps -a
REM ============================================================
set API=http://localhost:8000
set USER=demo-user
set FILE=test_files\t1.jpg
set API_SERVICE=backend

REM ============================================================
REM  1. Health
REM ============================================================
echo === 1. Health ===
curl -s %API%/health
echo.
echo.

REM ============================================================
REM  2. Без подписки -> 403
REM ============================================================
echo === 2. No subscription -^> 403 ===
curl -s -o NUL -w "HTTP %%{http_code}\n" -X POST "%API%/upload" -H "X-User-Id: no-sub-user" -F "file=@%FILE%"
echo.

REM ============================================================
REM  3. Загрузка под demo-user -> 200 + DOC_ID
REM ============================================================
echo === 3. Upload demo-user ===
for /f "tokens=2 delims=:," %%a in ('curl -s -X POST "%API%/upload" -H "X-User-Id: %USER%" -F "file=@%FILE%"') do (
    set DOC_ID=%%a
    set DOC_ID=!DOC_ID:"=!
)
echo DOC_ID=%DOC_ID%
echo.

REM ============================================================
REM  4. Список документов пользователя
REM ============================================================
echo === 4. List documents ===
curl -s "%API%/documents" -H "X-User-Id: %USER%"
echo.
echo.

REM ============================================================
REM  5. Вопрос по конкретному документу
REM ============================================================
echo === 5. Ask by doc_id ===
curl -s -X POST "%API%/ask" -H "X-User-Id: %USER%" -H "Content-Type: application/json" -d "{\"question\":\"Какой номер договора?\",\"doc_id\":\"%DOC_ID%\"}"
echo.
echo.

REM ============================================================
REM  5b. Вопрос по всем документам пользователя (без doc_id)
REM ============================================================
echo === 5b. Ask across all user documents ===
curl -s -X POST "%API%/ask" -H "X-User-Id: %USER%" -H "Content-Type: application/json" -d "{\"question\":\"Какой номер договора?\"}"
echo.
echo.

REM ============================================================
REM  6. Чужой пользователь -> 404
REM ============================================================
echo === 6. Other user -^> 404 ===
curl -s -o NUL -w "HTTP %%{http_code}\n" -X POST "%API%/ingest" -H "X-User-Id: other-user" -H "Content-Type: application/json" -d "{\"doc_id\":\"%DOC_ID%\"}"
echo.

REM ============================================================
REM  6b. Чужой пользователь спрашивает без doc_id -> sources: []
REM ============================================================
echo === 6b. Other user ask -^> empty sources ===
curl -s -X POST "%API%/ask" -H "X-User-Id: other-user" -H "Content-Type: application/json" -d "{\"question\":\"Какой номер договора?\"}"
echo.
echo.

REM ============================================================
REM  7. Chroma metadata (owner_id в чанках)
REM ============================================================
echo === 7. Chroma metadata ===
docker compose exec %API_SERVICE% python -c "import rag; print(rag.collection.get(limit=2)['metadatas'])"
echo.

REM ============================================================
REM  8. Лимит по размеру файла -> 402
REM ============================================================
echo === 8. File size limit -^> 402 ===
fsutil file createnew test_files\big.bin 11534336 >NUL 2>&1
curl -s -o NUL -w "HTTP %%{http_code}\n" -X POST "%API%/upload" -H "X-User-Id: %USER%" -F "file=@test_files\big.bin"
del test_files\big.bin >NUL 2>&1
echo.

echo === DONE ===
endlocal