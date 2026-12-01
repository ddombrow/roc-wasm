platform ""
    requires {} { main! : List(Str) => Try({}, [Exit(I32), ..]) }
    exposes [Echo]
    packages {}
    provides { "roc_main": main_for_host! }
    hosted {
        "roc_echo": Echo.echo!,
    }
    targets: {
        inputs_dir: "targets/",
        wasm32: {
            inputs: ["host.wasm", app],
            exports: ["wasm_main"],
        },
    }

import Echo

main_for_host! : List(Str) => I32
main_for_host! = |args|
    match main!(args) {
        Ok({}) => 0
        Err(Exit(code)) => code
        Err(other) => {
            Echo.echo!("Program exited with error: ${Str.inspect(other)}\n")
            1
        }
    }
