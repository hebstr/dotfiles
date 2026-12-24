---
name: bats-testing-patterns
description: "Use when writing or organizing Bats tests for shell scripts, doing TDD on shell utilities, or adding a shell test stage to a CI/CD pipeline."
---

# Bats Testing Patterns

Guidance for writing comprehensive unit tests for shell scripts using Bats (Bash Automated Testing System), including test patterns, fixtures, and best practices for production-grade shell testing.

## Use this skill when

- Writing unit tests for shell scripts
- Implementing TDD for scripts
- Setting up automated testing in CI/CD pipelines
- Testing edge cases and error conditions
- Validating behavior across shell environments

## Do not use this skill when

- The project does not use shell scripts
- You need integration tests beyond shell behavior
- The goal is only linting or formatting

## Instructions

- Determine the shell dialects and supported environments from the scripts' shebangs and the CI configuration.
- Set up a test structure with helpers and fixtures.
- Write tests for exit codes, output, and side effects, covering failure paths and not only the happy one.
- Assert that a command fails with `run ! cmd`, and put `bats_require_minimum_version 1.5.0` at the top of the file, without which each `run !` emits warning BW02.
- Add setup/teardown and run tests in CI.
- If detailed examples are required, open `resources/implementation-playbook.md`.

## Resources

- `resources/implementation-playbook.md` for detailed patterns and examples.
