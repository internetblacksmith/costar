# Gem Warnings in the Test Output

## What you will see

Running the specs with warnings enabled (`config.warnings = true` in `spec/spec_helper.rb`) prints warnings from the `axe-core-api` gem, which `axe-core-rspec` depends on:

```
.../gems/axe-core-api-<version>/lib/loader.rb:2: warning: loading in progress, circular require considered harmful
.../gems/axe-core-api-<version>/lib/chain_mail/chainable.rb:12: warning: method redefined; discarding old within
```

They appear when the accessibility specs load `axe-rspec`.

## Why they occur

Both come from the gem itself, not from this project:

- `loader.rb` and `axe/core.rb` require each other.
- `ChainMail` redefines methods that `Forwardable` has already defined.

The latest released version of the gem still has both. They do not affect the result of the accessibility checks.

## Why they are not suppressed

Silencing them would mean turning Ruby's warnings off while the gem loads, or filtering the warning stream. Either approach can also hide warnings from this project's own code, so the warnings are left visible.

To read test output without them:

```bash
bundle exec rspec 2>&1 | grep -v "warning:"
```

## Related: the `benchmark` gem

`benchmark` is no longer a default gem in current Ruby versions. `spec/performance/performance_spec.rb` uses it, so it is listed explicitly in the test group of the `Gemfile`.

## References

- axe-core gems: https://github.com/dequelabs/axe-core-gems
- benchmark gem: https://rubygems.org/gems/benchmark
