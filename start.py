"""Open the public port at once, then forward to LiteLLM when it is ready.

Vercel stops a container that is not listening within about 30 seconds,
and LiteLLM takes longer than that to start. Early requests wait here.
If LiteLLM exits, it is restarted instead of taking the container down.
"""
import asyncio
import os

PUBLIC, INTERNAL = 4000, 4001


async def pipe(reader, writer):
    try:
        while data := await reader.read(65536):
            writer.write(data)
            await writer.drain()
        writer.write_eof()
    except (ConnectionError, OSError):
        writer.close()


async def handle(client_reader, client_writer):
    for _ in range(480):  # wait up to 4 minutes for LiteLLM
        try:
            up_reader, up_writer = await asyncio.open_connection("127.0.0.1", INTERNAL)
            break
        except OSError:
            await asyncio.sleep(0.5)
    else:
        client_writer.close()
        return
    await asyncio.gather(pipe(client_reader, up_writer), pipe(up_reader, client_writer))
    up_writer.close()
    client_writer.close()


async def main():
    if url := os.environ.get("DATABASE_URL_UNPOOLED"):
        os.environ["DATABASE_URL"] = url
    server = await asyncio.start_server(handle, "0.0.0.0", PUBLIC)
    async with server:
        # Restart LiteLLM if it exits, for example when the database is
        # briefly unreachable at startup. Waiting requests ride it out.
        delay = 1
        while True:
            litellm = await asyncio.create_subprocess_exec(
                "/app/docker-entrypoint.sh", "--host", "127.0.0.1", "--port", str(INTERNAL)
            )
            started = asyncio.get_running_loop().time()
            code = await litellm.wait()
            if asyncio.get_running_loop().time() - started > 300:
                delay = 1  # it ran fine for a while, so retry quickly
            print(f"start.py: LiteLLM exited with code {code}, restarting in {delay}s", flush=True)
            await asyncio.sleep(delay)
            delay = min(delay * 2, 30)


asyncio.run(main())
