;; Test that legacy exception handling cannot be mixed with wide arithmetic in the same module.

;; Shared `tag` and `throw` are allowed with wide arithmetic when legacy EH is not used.

(module
  (tag $e (param i64 i64))
  (func (export "add128") (param i64 i64 i64 i64) (result i64 i64)
    local.get 0
    local.get 1
    local.get 2
    local.get 3
    i64.add128
  )
  (func (export "sub128") (param i64 i64 i64 i64) (result i64 i64)
    local.get 0
    local.get 1
    local.get 2
    local.get 3
    i64.sub128
  )
  (func (export "mul_wide_s") (param i64 i64) (result i64 i64)
    local.get 0
    local.get 1
    i64.mul_wide_s
  )
  (func (export "mul_wide_u") (param i64 i64) (result i64 i64)
    local.get 0
    local.get 1
    i64.mul_wide_u
  )
  (func (export "throw-sum") (param i64 i64 i64 i64)
    local.get 0
    local.get 1
    local.get 2
    local.get 3
    i64.add128
    throw $e
  )
)
(assert_return (invoke "add128" (i64.const 1) (i64.const 0) (i64.const -1) (i64.const 0)) (i64.const 0) (i64.const 1))
(assert_return (invoke "sub128" (i64.const 0) (i64.const 0) (i64.const 1) (i64.const 0)) (i64.const -1) (i64.const -1))
(assert_return (invoke "mul_wide_s" (i64.const -2) (i64.const 3)) (i64.const -6) (i64.const -1))
(assert_return (invoke "mul_wide_u" (i64.const -1) (i64.const 2)) (i64.const -2) (i64.const 1))
(assert_exception (invoke "throw-sum" (i64.const 1) (i64.const 2) (i64.const 3) (i64.const 4)))

;; Legacy exception handling and wide arithmetic may still coexist and interact across separate modules.

(module
  (func (export "add128") (param i64 i64 i64 i64) (result i64 i64)
    local.get 0
    local.get 1
    local.get 2
    local.get 3
    i64.add128
  )
)
(register "wide")

(module
  (func $add128 (import "wide" "add128") (param i64 i64 i64 i64) (result i64 i64))
  (tag $e (param i64 i64))

  (func (export "throw-wide-add") (param i64 i64 i64 i64) (result i64 i64)
    try (result i64 i64)
      local.get 0
      local.get 1
      local.get 2
      local.get 3
      call $add128
      throw $e
    catch $e
    end
  )
)
(assert_return (invoke "throw-wide-add" (i64.const 1) (i64.const 0) (i64.const -1) (i64.const 0)) (i64.const 0) (i64.const 1))


;; Text format: catchless try + each wide arithmetic instruction

(assert_malformed
  (module quote
    "(func "
      "try end "
      "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
      "i64.add128 "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(func "
      "try end "
      "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
      "i64.sub128 "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(func "
      "try end "
      "i64.const 0 i64.const 0 "
      "i64.mul_wide_s "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(func "
      "try end "
      "i64.const 0 i64.const 0 "
      "i64.mul_wide_u "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)


;; Text format: try-catch, try-catch_all-rethrow, try-delegate + wide arithmetic

(assert_malformed
  (module quote
    "(tag $e) "
    "(func "
      "try catch $e end "
      "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
      "i64.add128 "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(func "
      "try catch_all rethrow 0 end "
      "i64.const 0 i64.const 0 "
      "i64.mul_wide_u "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(func "
      "try delegate 0 "
      "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
      "i64.sub128 "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)


;; Text format: different functions in both orders

(assert_malformed
  (module quote
    "(func try end) "
    "(func "
      "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
      "i64.add128 "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(func "
      "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
      "i64.add128 "
      "drop drop"
    ") "
    "(func try end)"
  )
  "legacy exception handling"
)


;; Text format: nested inside try / catch / catch_all bodies

(assert_malformed
  (module quote
    "(tag $e) "
    "(func "
      "try "
        "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
        "i64.add128 "
        "drop drop "
      "catch $e "
      "end"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(tag $e) "
    "(func "
      "try "
      "catch $e "
        "i64.const 0 i64.const 0 "
        "i64.mul_wide_s "
        "drop drop "
      "end"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(func "
      "try "
      "catch_all "
        "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
        "i64.sub128 "
        "drop drop "
      "end"
    ")"
  )
  "legacy exception handling"
)


;; Text format: unreachable code combinations

(assert_malformed
  (module quote
    "(func unreachable try end) "
    "(func "
      "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
      "i64.add128 "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(func try end) "
    "(func "
      "unreachable "
      "i64.const 0 i64.const 0 i64.const 0 i64.const 0 "
      "i64.add128 "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)

(assert_malformed
  (module quote
    "(func "
      "unreachable "
      "try end "
      "i64.const 0 i64.const 0 "
      "i64.mul_wide_u "
      "drop drop"
    ")"
  )
  "legacy exception handling"
)


;; Binary format: catchless try + each wide arithmetic instruction

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0a\13\01"                         ;; Code section: 1 func
    "\11\00"                            ;;   len 17, 0 locals
    "\06\40\0b"                         ;;   try void end
    "\42\00\42\00\42\00\42\00"          ;;   i64.const 0 x4
    "\fc\13"                            ;;   i64.add128
    "\1a\1a"                            ;;   drop drop
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0a\13\01"                         ;; Code section: 1 func
    "\11\00"                            ;;   len 17, 0 locals
    "\06\40\0b"                         ;;   try void end
    "\42\00\42\00\42\00\42\00"          ;;   i64.const 0 x4
    "\fc\14"                            ;;   i64.sub128
    "\1a\1a"                            ;;   drop drop
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0a\0f\01"                         ;; Code section: 1 func
    "\0d\00"                            ;;   len 13, 0 locals
    "\06\40\0b"                         ;;   try void end
    "\42\00\42\00"                      ;;   i64.const 0 x2
    "\fc\15"                            ;;   i64.mul_wide_s
    "\1a\1a"                            ;;   drop drop
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0a\0f\01"                         ;; Code section: 1 func
    "\0d\00"                            ;;   len 13, 0 locals
    "\06\40\0b"                         ;;   try void end
    "\42\00\42\00"                      ;;   i64.const 0 x2
    "\fc\16"                            ;;   i64.mul_wide_u
    "\1a\1a"                            ;;   drop drop
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)


;; Binary format: try-catch, try-catch_all-rethrow, try-delegate + wide arithmetic

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0d\03\01\00\00"                   ;; Tag section: tag 0 (attribute 0, type 0)
    "\0a\15\01"                         ;; Code section: 1 func
    "\13\00"                            ;;   len 19, 0 locals
    "\06\40\07\00\0b"                   ;;   try void catch 0 end
    "\42\00\42\00\42\00\42\00"          ;;   i64.const 0 x4
    "\fc\13"                            ;;   i64.add128
    "\1a\1a"                            ;;   drop drop
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0a\12\01"                         ;; Code section: 1 func
    "\10\00"                            ;;   len 16, 0 locals
    "\06\40\19\09\00\0b"                ;;   try void catch_all rethrow 0 end
    "\42\00\42\00"                      ;;   i64.const 0 x2
    "\fc\16"                            ;;   i64.mul_wide_u
    "\1a\1a"                            ;;   drop drop
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0a\14\01"                         ;; Code section: 1 func
    "\12\00"                            ;;   len 18, 0 locals
    "\06\40\18\00"                      ;;   try void delegate 0
    "\42\00\42\00\42\00\42\00"          ;;   i64.const 0 x4
    "\fc\14"                            ;;   i64.sub128
    "\1a\1a"                            ;;   drop drop
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)


;; Binary format: different functions in both orders

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\03\02\00\00"                   ;; Function section: funcs 0, 1 (type 0)
    "\0a\16\02"                         ;; Code section: 2 funcs
    "\05\00\06\40\0b\0b"                ;;   func 0: len 5, try void end, end
    "\0e\00\42\00\42\00\42\00\42\00"    ;;   func 1: len 14, i64.const 0 x4
    "\fc\13\1a\1a\0b"                   ;;           i64.add128, drop drop, end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\03\02\00\00"                   ;; Function section: funcs 0, 1 (type 0)
    "\0a\16\02"                         ;; Code section: 2 funcs
    "\0e\00\42\00\42\00\42\00\42\00"    ;;   func 0: len 14, i64.const 0 x4
    "\fc\13\1a\1a\0b"                   ;;           i64.add128, drop drop, end
    "\05\00\06\40\0b\0b"                ;;   func 1: len 5, try void end, end
  )
  "legacy exception handling"
)


;; Binary format: nested inside try / catch / catch_all bodies

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0d\03\01\00\00"                   ;; Tag section: tag 0 (attribute 0, type 0)
    "\0a\15\01"                         ;; Code section: 1 func
    "\13\00"                            ;;   len 19, 0 locals
    "\06\40"                            ;;   try void
    "\42\00\42\00\42\00\42\00"          ;;     i64.const 0 x4
    "\fc\13\1a\1a"                      ;;     i64.add128, drop drop
    "\07\00\0b"                         ;;   catch 0 end
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0d\03\01\00\00"                   ;; Tag section: tag 0 (attribute 0, type 0)
    "\0a\11\01"                         ;; Code section: 1 func
    "\0f\00"                            ;;   len 15, 0 locals
    "\06\40\07\00"                      ;;   try void catch 0
    "\42\00\42\00"                      ;;     i64.const 0 x2
    "\fc\15\1a\1a"                      ;;     i64.mul_wide_s, drop drop
    "\0b"                               ;;   end
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0a\14\01"                         ;; Code section: 1 func
    "\12\00"                            ;;   len 18, 0 locals
    "\06\40\19"                         ;;   try void catch_all
    "\42\00\42\00\42\00\42\00"          ;;     i64.const 0 x4
    "\fc\14\1a\1a"                      ;;     i64.sub128, drop drop
    "\0b"                               ;;   end
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)


;; Binary format: unreachable code combinations

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\03\02\00\00"                   ;; Function section: funcs 0, 1 (type 0)
    "\0a\17\02"                         ;; Code section: 2 funcs
    "\06\00\00\06\40\0b\0b"             ;;   func 0: len 6, unreachable, try void end, end
    "\0e\00\42\00\42\00\42\00\42\00"    ;;   func 1: len 14, i64.const 0 x4
    "\fc\13\1a\1a\0b"                   ;;           i64.add128, drop drop, end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\03\02\00\00"                   ;; Function section: funcs 0, 1 (type 0)
    "\0a\17\02"                         ;; Code section: 2 funcs
    "\05\00\06\40\0b\0b"                ;;   func 0: len 5, try void end, end
    "\0f\00\00\42\00\42\00\42\00\42\00" ;;   func 1: len 15, unreachable, i64.const 0 x4
    "\fc\13\1a\1a\0b"                   ;;           i64.add128, drop drop, end
  )
  "legacy exception handling"
)

(assert_malformed
  (module binary
    "\00asm" "\01\00\00\00"
    "\01\04\01\60\00\00"                ;; Type section: type 0 = func () -> ()
    "\03\02\01\00"                      ;; Function section: func 0 (type 0)
    "\0a\10\01"                         ;; Code section: 1 func
    "\0e\00"                            ;;   len 14, 0 locals
    "\00"                               ;;   unreachable
    "\06\40\0b"                         ;;   try void end
    "\42\00\42\00"                      ;;   i64.const 0 x2
    "\fc\16\1a\1a"                      ;;   i64.mul_wide_u, drop drop
    "\0b"                               ;;   end
  )
  "legacy exception handling"
)
