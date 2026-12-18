BINDIR ?= $(HOME)/.local/bin

.PHONY: install uninstall test

install:
	mkdir -p $(BINDIR)
	ln -sf $(CURDIR)/claude-config-install $(BINDIR)/claude-config-install
	ln -sf $(CURDIR)/claude-config-push $(BINDIR)/claude-config-push
	ln -sf $(CURDIR)/agentctl-share $(BINDIR)/agentctl-share
	@echo "Linked $(BINDIR)/claude-config-install -> $(CURDIR)/claude-config-install"
	@echo "Linked $(BINDIR)/claude-config-push -> $(CURDIR)/claude-config-push"
	@echo "Linked $(BINDIR)/agentctl-share -> $(CURDIR)/agentctl-share"

uninstall:
	rm -f $(BINDIR)/claude-config-install $(BINDIR)/claude-config-push $(BINDIR)/agentctl-share

test:
	tests/run
