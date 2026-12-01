import { readFile } from "node:fs/promises";

const bytes = await readFile(new URL("./hello.wasm", import.meta.url));
let memory;
const str = (ptr, len) => new TextDecoder().decode(new Uint8Array(memory.buffer, ptr, len));

const { instance } = await WebAssembly.instantiate(bytes, {
  env: {
    js_print: (ptr, len) => console.log(str(ptr, len)),
    js_panic: (ptr, len) => { throw new Error("Roc crashed: " + str(ptr, len)); },
  },
});
memory = instance.exports.memory;
instance.exports.wasm_main();
