# Contributing to Catalyst Deployer

Thank you for your interest in contributing to Catalyst Deployer! This document provides guidelines and instructions for contributing.

## Code of Conduct

- Be respectful and inclusive
- Provide constructive feedback
- Focus on the code, not the person
- Help others learn and grow

## Getting Started

### 1. Fork and Clone

```bash
git clone https://github.com/scozzadroid-cpu/catalyst-deployer.git
cd catalyst-deployer
```

### 2. Create a Feature Branch

```bash
git checkout -b feature/your-feature-name
# or for bug fixes:
git checkout -b fix/bug-name
```

### 3. Make Your Changes

- Keep changes focused and minimal
- Write clear, descriptive commit messages
- Test thoroughly before submitting

## Contribution Types

### Bug Reports

When reporting bugs, include:
- PowerShell version (`$PSVersionTable`)
- Windows version
- Exact reproduction steps
- Expected vs. actual behavior
- Relevant log output

**Issue Template:**
```markdown
**Environment**
- PowerShell: [version]
- Windows: [version]

**Description**
[Clear description of the bug]

**Reproduction Steps**
1. [Step 1]
2. [Step 2]
3. [Step 3]

**Expected Behavior**
[What should happen]

**Actual Behavior**
[What actually happens]

**Logs/Screenshots**
[Include relevant logs or screenshots]
```

### Feature Requests

Describe:
- The problem/use case
- Proposed solution
- Alternative approaches considered
- Potential impact

**Template:**
```markdown
**Problem**
[Description of the problem]

**Solution**
[Proposed solution]

**Alternatives**
[Any alternatives considered]

**Additional Context**
[Any other relevant information]
```

### Code Improvements

- Follow PowerShell best practices
- Improve performance where possible
- Add comments for complex logic
- Ensure backward compatibility

## Code Style Guidelines

### PowerShell Standards

```powershell
# Use proper naming conventions
# Functions: Verb-Noun (PascalCase)
function Get-InstallerConfig {
    param([string]$ConfigPath)
}

# Variables: camelCase or $Script:PascalCase for globals
$config = @{}
$Script:LogPath = "C:\Logs"

# Indent with 4 spaces
if ($condition) {
    Write-Host "Message"
}

# Use hashtables for configuration
$Config = @{
    Key = "Value"
    Number = 42
}

# Write clear comments
# This comment explains WHY, not WHAT
$delay = 5000  # Allow system to stabilize before proceeding
```

### Documentation Standards

- Use clear, concise English
- Explain the "why" in comments
- Keep lines under 100 characters
- Use markdown for documentation
- Include examples where helpful

## Testing Requirements

### Before Submitting a PR

1. **Manual Testing**
   ```powershell
   .\install.ps1 -Silent
   .\install.ps1 -Uninstall -Silent
   .\install.ps1 -Quick
   ```

2. **Error Handling**
   - Test with missing files
   - Test with insufficient permissions
   - Test with invalid configuration

3. **Logging Verification**
   - Check log file is created
   - Verify log entries are correct
   - Test log rotation if modified

4. **Platform Testing**
   - Windows 10/11
   - Windows Server 2019/2022
   - PowerShell 5.1 and 7.x (if applicable)

## Commit Message Format

Follow conventional commits:

```
<type>(<scope>): <subject>

<body>

<footer>
```

### Types
- **feat**: New feature
- **fix**: Bug fix
- **docs**: Documentation changes
- **style**: Code style (formatting, missing semicolons, etc.)
- **refactor**: Code refactoring without feature change
- **perf**: Performance improvements
- **test**: Adding or updating tests
- **chore**: Maintenance tasks

### Examples

```
feat(gui): add dark mode support

Adds support for dark color scheme in Windows Forms interface.
Includes new configuration option EnableDarkMode.

Closes #42
```

```
fix(logging): prevent log file encoding errors

Fixed issue where non-ASCII characters in logs caused encoding errors.
Changed encoding to UTF-8 for better compatibility.
```

```
docs(readme): update installation instructions

Updated README.md with clearer quick start guide and added
troubleshooting section.
```

## Pull Request Process

### Before Creating PR

- [ ] Code follows style guidelines
- [ ] Comments and docs are in English
- [ ] Changes are tested locally
- [ ] No hardcoded credentials or sensitive data
- [ ] Commit messages are clear and descriptive
- [ ] Changes are squashed into logical commits

### Creating a PR

1. Push to your fork: `git push origin feature/your-feature`
2. Open PR on GitHub with clear title and description
3. Link related issues: `Closes #123`
4. Wait for review

### PR Description Template

```markdown
## Description
[Brief description of changes]

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Documentation update
- [ ] Code refactoring

## Testing
- [ ] Tested on Windows 10/11
- [ ] Tested on Windows Server
- [ ] GUI mode tested
- [ ] Silent mode tested
- [ ] Uninstall tested

## Related Issues
Closes #[issue number]

## Screenshots (if applicable)
[Any relevant screenshots]

## Additional Notes
[Any other context]
```

### Review Process

- A maintainer will review your PR
- Changes may be requested
- Once approved, PR will be merged
- Your contribution will be credited

## Documentation Contributions

For documentation improvements:

1. Create a branch: `git checkout -b docs/improvement-name`
2. Edit relevant markdown files
3. Verify formatting renders correctly
4. Submit PR as normal

Documentation files:
- `README.md` - Main documentation
- `docs/CONFIGURATION.md` - Configuration guide
- `docs/EXAMPLES.md` - Real-world examples
- `docs/TROUBLESHOOTING.md` - Common issues

## Reporting Security Issues

**Do not** open public issues for security vulnerabilities.

Instead, email: [security contact will be added]

Include:
- Description of vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if applicable)

## Questions or Need Help?

- Open a GitHub Discussion
- Check existing issues
- Review the documentation

## Recognition

Contributors will be:
- Added to README.md contributors section
- Thanked in release notes
- Credited in commit messages

## License

By contributing, you agree your code will be licensed under MIT License.

---

**Thank you for contributing to Catalyst Deployer! 🎉**
