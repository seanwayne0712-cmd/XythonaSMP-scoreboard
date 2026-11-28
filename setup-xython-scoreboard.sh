#!/bin/bash
# XythonScoreboard — one-shot bootstrap for Codespaces
set -e
ROOT="XythonScoreboard"
if [ -d "$ROOT" ]; then
  echo "Removing old $ROOT..."
  rm -rf "$ROOT"
fi
mkdir -p "$ROOT/src/main/java/com/xython/scoreboard/"{listener,command,manager,util}
mkdir -p "$ROOT/src/main/resources"

cat > "$ROOT/pom.xml" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 http://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    <groupId>com.xython</groupId>
    <artifactId>XythonScoreboard</artifactId>
    <version>1.0.0</version>
    <packaging>jar</packaging>
    <name>XythonScoreboard</name>
    <properties>
        <java.version>21</java.version>
        <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
    </properties>
    <repositories>
        <repository>
            <id>papermc</id>
            <url>https://repo.papermc.io/repository/maven-public/</url>
        </repository>
        <repository>
            <id>placeholderapi</id>
            <url>https://repo.extendedclip.com/content/repositories/placeholderapi/</url>
        </repository>
        <repository>
            <id>jitpack.io</id>
            <url>https://jitpack.io</url>
        </repository>
    </repositories>
    <dependencies>
        <dependency>
            <groupId>io.papermc.paper</groupId>
            <artifactId>paper-api</artifactId>
            <version>1.21.1-R0.1-SNAPSHOT</version>
            <scope>provided</scope>
        </dependency>
        <dependency>
            <groupId>me.clip</groupId>
            <artifactId>placeholderapi</artifactId>
            <version>2.11.6</version>
            <scope>provided</scope>
        </dependency>
        <dependency>
            <groupId>com.github.MilkBowl</groupId>
            <artifactId>VaultAPI</artifactId>
            <version>1.7.1</version>
            <scope>provided</scope>
        </dependency>
    </dependencies>
    <build>
        <finalName>XythonScoreboard-1.0.0</finalName>
        <plugins>
            <plugin>
                <groupId>org.apache.maven.plugins</groupId>
                <artifactId>maven-compiler-plugin</artifactId>
                <version>3.13.0</version>
                <configuration>
                    <release>21</release>
                </configuration>
            </plugin>
        </plugins>
        <resources>
            <resource>
                <directory>src/main/resources</directory>
                <filtering>true</filtering>
            </resource>
        </resources>
    </build>
</project>
EOF

cat > "$ROOT/src/main/resources/plugin.yml" << 'EOF'
name: XythonScoreboard
version: '1.0.0'
main: com.xython.scoreboard.XythonScoreboard
api-version: '1.21'
author: Xython
description: Clean Donut-style scoreboard for Xythonasmp
softdepend: [Vault, PlaceholderAPI]

commands:
  xythonscoreboard:
    description: Main scoreboard admin command
    aliases: [xsb, xysb]
    permission: xythonscoreboard.admin
    usage: /xythonscoreboard <reload|toggle>
  scoreboard:
    description: Toggle your scoreboard
    aliases: [sb, sidebar]
    permission: xythonscoreboard.use
    usage: /scoreboard

permissions:
  xythonscoreboard.use:
    description: See and toggle the scoreboard
    default: true
  xythonscoreboard.admin:
    description: Reload and admin commands
    default: op
EOF

cat > "$ROOT/src/main/resources/config.yml" << 'EOF'
# ============================================================
#  XythonScoreboard - Xythonasmp
#  Clean Donut-style layout
# ============================================================

settings:
  update-interval: 20
  animate-title: true
  title-animation-ticks: 4
  hide-numbers: true

title-frames:
  - "&b&lXython&f&lasmp"
  - "&3&lXython&f&lasmp"
  - "&b&lXython&f&lasmp"
  - "&f&lXython&b&lasmp"

lines:
  - "&8&m              "
  - "&a$ &fMoney &a%money%"
  - "&c🗡 &fKills &c%kills%"
  - "&6☠ &fDeaths &6%deaths%"
  - "&e⌚ &fPlaytime &e%playtime%"
  - "&b👥 &fOnline &b%online%&7/&b%max%"
  - "&8&m              "
  - "&7play.xythonasmp"

no-economy: "0"
playtime-format: "%h%h %m%m"
EOF

# Java sources via python
python3 - << 'PY'
from pathlib import Path
root = Path("XythonScoreboard/src/main/java/com/xython/scoreboard")

files = {}

files["XythonScoreboard.java"] = r'''package com.xython.scoreboard;

import com.xython.scoreboard.command.ScoreboardCommand;
import com.xython.scoreboard.command.ToggleCommand;
import com.xython.scoreboard.listener.PlayerListener;
import com.xython.scoreboard.manager.DataManager;
import com.xython.scoreboard.manager.ScoreboardManager;
import net.milkbowl.vault.economy.Economy;
import org.bukkit.Bukkit;
import org.bukkit.plugin.RegisteredServiceProvider;
import org.bukkit.plugin.java.JavaPlugin;

public final class XythonScoreboard extends JavaPlugin {

    private static XythonScoreboard instance;
    private ScoreboardManager scoreboardManager;
    private DataManager dataManager;
    private Economy economy;
    private boolean placeholderApi;

    @Override
    public void onEnable() {
        instance = this;
        saveDefaultConfig();
        this.dataManager = new DataManager(this);
        this.dataManager.load();
        setupEconomy();
        this.placeholderApi = Bukkit.getPluginManager().getPlugin("PlaceholderAPI") != null;
        this.scoreboardManager = new ScoreboardManager(this);
        this.scoreboardManager.start();
        getCommand("xythonscoreboard").setExecutor(new ScoreboardCommand(this));
        getCommand("scoreboard").setExecutor(new ToggleCommand(this));
        Bukkit.getPluginManager().registerEvents(new PlayerListener(this), this);
        Bukkit.getOnlinePlayers().forEach(scoreboardManager::createBoard);
        getLogger().info("XythonScoreboard enabled — Xythonasmp");
    }

    @Override
    public void onDisable() {
        if (scoreboardManager != null) scoreboardManager.stop();
        if (dataManager != null) dataManager.save();
        Bukkit.getOnlinePlayers().forEach(p -> p.setScoreboard(Bukkit.getScoreboardManager().getMainScoreboard()));
    }

    private void setupEconomy() {
        if (Bukkit.getPluginManager().getPlugin("Vault") == null) return;
        RegisteredServiceProvider<Economy> rsp = getServer().getServicesManager().getRegistration(Economy.class);
        if (rsp != null) economy = rsp.getProvider();
    }

    public void reload() {
        reloadConfig();
        dataManager.save();
        scoreboardManager.stop();
        scoreboardManager = new ScoreboardManager(this);
        scoreboardManager.start();
        Bukkit.getOnlinePlayers().forEach(scoreboardManager::createBoard);
    }

    public static XythonScoreboard get() { return instance; }
    public ScoreboardManager boards() { return scoreboardManager; }
    public DataManager data() { return dataManager; }
    public Economy economy() { return economy; }
    public boolean hasPapi() { return placeholderApi; }
}
'''

files["manager/DataManager.java"] = r'''package com.xython.scoreboard.manager;

import com.xython.scoreboard.XythonScoreboard;
import org.bukkit.configuration.file.FileConfiguration;
import org.bukkit.configuration.file.YamlConfiguration;
import org.bukkit.entity.Player;

import java.io.File;
import java.io.IOException;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

public final class DataManager {

    private final XythonScoreboard plugin;
    private final File file;
    private FileConfiguration yaml;
    private final Map<UUID, PlayerStats> cache = new HashMap<>();
    private final Map<UUID, Boolean> hidden = new HashMap<>();

    public DataManager(XythonScoreboard plugin) {
        this.plugin = plugin;
        this.file = new File(plugin.getDataFolder(), "playerdata.yml");
    }

    public void load() {
        if (!file.exists()) {
            try {
                plugin.getDataFolder().mkdirs();
                file.createNewFile();
            } catch (IOException e) {
                plugin.getLogger().warning("Could not create playerdata.yml");
            }
        }
        yaml = YamlConfiguration.loadConfiguration(file);
        cache.clear();
        hidden.clear();
        if (yaml.getConfigurationSection("players") != null) {
            for (String key : yaml.getConfigurationSection("players").getKeys(false)) {
                try {
                    UUID id = UUID.fromString(key);
                    int kills = yaml.getInt("players." + key + ".kills", 0);
                    int deaths = yaml.getInt("players." + key + ".deaths", 0);
                    long playSeconds = yaml.getLong("players." + key + ".playSeconds", 0L);
                    cache.put(id, new PlayerStats(kills, deaths, playSeconds));
                    if (yaml.getBoolean("players." + key + ".hidden", false)) {
                        hidden.put(id, true);
                    }
                } catch (IllegalArgumentException ignored) {}
            }
        }
    }

    public void save() {
        if (yaml == null) return;
        for (Map.Entry<UUID, PlayerStats> e : cache.entrySet()) {
            String path = "players." + e.getKey();
            PlayerStats s = e.getValue();
            yaml.set(path + ".kills", s.kills);
            yaml.set(path + ".deaths", s.deaths);
            yaml.set(path + ".playSeconds", s.playSeconds);
            yaml.set(path + ".hidden", hidden.getOrDefault(e.getKey(), false));
        }
        try {
            yaml.save(file);
        } catch (IOException e) {
            plugin.getLogger().warning("Could not save playerdata.yml");
        }
    }

    public PlayerStats stats(UUID id) {
        return cache.computeIfAbsent(id, k -> new PlayerStats(0, 0, 0L));
    }

    public void addKill(Player p) { stats(p.getUniqueId()).kills++; }
    public void addDeath(Player p) { stats(p.getUniqueId()).deaths++; }
    public void addPlaySecond(Player p) { stats(p.getUniqueId()).playSeconds++; }

    public boolean isHidden(UUID id) { return hidden.getOrDefault(id, false); }
    public void setHidden(UUID id, boolean value) { hidden.put(id, value); }
    public void toggleHidden(UUID id) { setHidden(id, !isHidden(id)); }

    public static final class PlayerStats {
        public int kills, deaths;
        public long playSeconds;
        public PlayerStats(int kills, int deaths, long playSeconds) {
            this.kills = kills; this.deaths = deaths; this.playSeconds = playSeconds;
        }
        public double kdr() {
            if (deaths == 0) return kills;
            return Math.round((kills / (double) deaths) * 100.0) / 100.0;
        }
        public String playtimeFormatted(String format) {
            long total = playSeconds;
            long h = total / 3600;
            long m = (total % 3600) / 60;
            return format.replace("%h%", String.valueOf(h)).replace("%m%", String.valueOf(m));
        }
    }
}
'''

files["manager/ScoreboardManager.java"] = r'''package com.xython.scoreboard.manager;

import com.xython.scoreboard.XythonScoreboard;
import com.xython.scoreboard.util.ColorUtil;
import me.clip.placeholderapi.PlaceholderAPI;
import net.milkbowl.vault.economy.Economy;
import org.bukkit.Bukkit;
import org.bukkit.ChatColor;
import org.bukkit.configuration.file.FileConfiguration;
import org.bukkit.entity.Player;
import org.bukkit.scheduler.BukkitTask;
import org.bukkit.scoreboard.*;

import java.text.DecimalFormat;
import java.util.*;

public final class ScoreboardManager {

    private final XythonScoreboard plugin;
    private final Map<UUID, Scoreboard> boards = new HashMap<>();
    private final DecimalFormat moneyFormat = new DecimalFormat("#,##0.#");
    private BukkitTask updateTask, titleTask, playtimeTask;
    private int titleIndex = 0;

    public ScoreboardManager(XythonScoreboard plugin) { this.plugin = plugin; }

    public void start() {
        FileConfiguration cfg = plugin.getConfig();
        int interval = Math.max(5, cfg.getInt("settings.update-interval", 20));
        int titleTicks = Math.max(2, cfg.getInt("settings.title-animation-ticks", 4));
        updateTask = Bukkit.getScheduler().runTaskTimer(plugin, this::updateAll, 20L, interval);
        if (cfg.getBoolean("settings.animate-title", true)) {
            titleTask = Bukkit.getScheduler().runTaskTimer(plugin, this::cycleTitle, titleTicks, titleTicks);
        }
        playtimeTask = Bukkit.getScheduler().runTaskTimer(plugin, () -> {
            for (Player p : Bukkit.getOnlinePlayers()) {
                if (!plugin.data().isHidden(p.getUniqueId())) plugin.data().addPlaySecond(p);
            }
        }, 20L, 20L);
    }

    public void stop() {
        if (updateTask != null) updateTask.cancel();
        if (titleTask != null) titleTask.cancel();
        if (playtimeTask != null) playtimeTask.cancel();
        boards.clear();
    }

    public void createBoard(Player player) {
        if (plugin.data().isHidden(player.getUniqueId())) {
            player.setScoreboard(Bukkit.getScoreboardManager().getMainScoreboard());
            boards.remove(player.getUniqueId());
            return;
        }
        Scoreboard board = Bukkit.getScoreboardManager().getNewScoreboard();
        Objective obj = board.registerNewObjective("xython", Criteria.DUMMY, ColorUtil.color(currentTitle()));
        obj.setDisplaySlot(DisplaySlot.SIDEBAR);

        List<String> lines = plugin.getConfig().getStringList("lines");
        int score = lines.size();
        Set<String> used = new HashSet<>();
        for (String raw : lines) {
            String parsed = parse(player, raw);
            String entry = uniqueEntry(parsed, used);
            used.add(ChatColor.stripColor(entry));
            Team team = board.registerNewTeam("l" + score);
            team.addEntry(entry);
            obj.getScore(entry).setScore(score);
            score--;
        }
        player.setScoreboard(board);
        boards.put(player.getUniqueId(), board);
    }

    public void removeBoard(Player player) {
        boards.remove(player.getUniqueId());
        player.setScoreboard(Bukkit.getScoreboardManager().getMainScoreboard());
    }

    public void updateAll() {
        for (Player p : Bukkit.getOnlinePlayers()) {
            if (plugin.data().isHidden(p.getUniqueId())) continue;
            if (!boards.containsKey(p.getUniqueId())) createBoard(p);
            else refresh(p);
        }
    }

    private void refresh(Player player) {
        Scoreboard board = boards.get(player.getUniqueId());
        if (board == null) return;
        Objective obj = board.getObjective("xython");
        if (obj == null) { createBoard(player); return; }
        obj.setDisplayName(ColorUtil.color(currentTitle()));
        for (String entry : new HashSet<>(board.getEntries())) board.resetScores(entry);
        for (Team t : new HashSet<>(board.getTeams())) t.unregister();
        List<String> lines = plugin.getConfig().getStringList("lines");
        int score = lines.size();
        Set<String> used = new HashSet<>();
        for (String raw : lines) {
            String parsed = parse(player, raw);
            String entry = uniqueEntry(parsed, used);
            used.add(ChatColor.stripColor(entry));
            Team team = board.registerNewTeam("l" + score);
            team.addEntry(entry);
            obj.getScore(entry).setScore(score);
            score--;
        }
    }

    private void cycleTitle() {
        List<String> frames = plugin.getConfig().getStringList("title-frames");
        if (frames.isEmpty()) return;
        titleIndex = (titleIndex + 1) % frames.size();
        String title = ColorUtil.color(frames.get(titleIndex));
        for (Scoreboard board : boards.values()) {
            Objective obj = board.getObjective("xython");
            if (obj != null) obj.setDisplayName(title);
        }
    }

    private String currentTitle() {
        List<String> frames = plugin.getConfig().getStringList("title-frames");
        if (frames.isEmpty()) return "&b&lXython&f&lasmp";
        return frames.get(Math.min(titleIndex, frames.size() - 1));
    }

    private String parse(Player player, String input) {
        DataManager.PlayerStats stats = plugin.data().stats(player.getUniqueId());
        String out = input
                .replace("%player%", player.getName())
                .replace("%kills%", String.valueOf(stats.kills))
                .replace("%deaths%", String.valueOf(stats.deaths))
                .replace("%kdr%", String.valueOf(stats.kdr()))
                .replace("%playtime%", stats.playtimeFormatted(plugin.getConfig().getString("playtime-format", "%h%h %m%m")))
                .replace("%online%", String.valueOf(Bukkit.getOnlinePlayers().size()))
                .replace("%max%", String.valueOf(Bukkit.getMaxPlayers()))
                .replace("%ping%", String.valueOf(player.getPing()))
                .replace("%rank%", rankOf(player))
                .replace("%money%", moneyOf(player));
        if (plugin.hasPapi()) out = PlaceholderAPI.setPlaceholders(player, out);
        return ColorUtil.color(out);
    }

    private String moneyOf(Player player) {
        Economy eco = plugin.economy();
        if (eco == null) return plugin.getConfig().getString("no-economy", "0");
        double bal = eco.getBalance(player);
        if (bal >= 1_000_000_000) return moneyFormat.format(bal / 1_000_000_000) + "B";
        if (bal >= 1_000_000) return moneyFormat.format(bal / 1_000_000) + "M";
        if (bal >= 1_000) return moneyFormat.format(bal / 1_000) + "K";
        return moneyFormat.format(bal);
    }

    private String rankOf(Player player) {
        if (player.hasPermission("group.owner") || player.isOp()) return "Owner";
        if (player.hasPermission("group.admin")) return "Admin";
        if (player.hasPermission("group.mod") || player.hasPermission("group.moderator")) return "Mod";
        if (player.hasPermission("group.vip") || player.hasPermission("group.mvp")) return "VIP";
        return "Member";
    }

    private String uniqueEntry(String text, Set<String> used) {
        String base = text.length() > 40 ? text.substring(0, 40) : text;
        String stripped = ChatColor.stripColor(base);
        if (!used.contains(stripped)) return base;
        StringBuilder sb = new StringBuilder(base);
        ChatColor[] colors = ChatColor.values();
        int i = 0;
        while (used.contains(ChatColor.stripColor(sb.toString())) && i < 20) {
            sb.append(colors[i % colors.length]);
            i++;
        }
        return sb.toString();
    }
}
'''

files["listener/PlayerListener.java"] = r'''package com.xython.scoreboard.listener;

import com.xython.scoreboard.XythonScoreboard;
import org.bukkit.entity.Player;
import org.bukkit.event.EventHandler;
import org.bukkit.event.EventPriority;
import org.bukkit.event.Listener;
import org.bukkit.event.entity.PlayerDeathEvent;
import org.bukkit.event.player.PlayerJoinEvent;
import org.bukkit.event.player.PlayerQuitEvent;

public final class PlayerListener implements Listener {
    private final XythonScoreboard plugin;
    public PlayerListener(XythonScoreboard plugin) { this.plugin = plugin; }

    @EventHandler
    public void onJoin(PlayerJoinEvent event) {
        Player player = event.getPlayer();
        plugin.getServer().getScheduler().runTaskLater(plugin, () -> {
            if (player.isOnline()) plugin.boards().createBoard(player);
        }, 10L);
    }

    @EventHandler
    public void onQuit(PlayerQuitEvent event) {
        plugin.boards().removeBoard(event.getPlayer());
        plugin.data().save();
    }

    @EventHandler(priority = EventPriority.MONITOR)
    public void onDeath(PlayerDeathEvent event) {
        Player dead = event.getEntity();
        plugin.data().addDeath(dead);
        Player killer = dead.getKiller();
        if (killer != null && !killer.equals(dead)) plugin.data().addKill(killer);
    }
}
'''

files["command/ScoreboardCommand.java"] = r'''package com.xython.scoreboard.command;

import com.xython.scoreboard.XythonScoreboard;
import com.xython.scoreboard.util.ColorUtil;
import org.bukkit.command.Command;
import org.bukkit.command.CommandExecutor;
import org.bukkit.command.CommandSender;
import org.bukkit.command.TabCompleter;
import org.bukkit.entity.Player;
import org.jetbrains.annotations.NotNull;
import org.jetbrains.annotations.Nullable;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.stream.Collectors;

public final class ScoreboardCommand implements CommandExecutor, TabCompleter {
    private final XythonScoreboard plugin;
    public ScoreboardCommand(XythonScoreboard plugin) { this.plugin = plugin; }

    @Override
    public boolean onCommand(@NotNull CommandSender sender, @NotNull Command command, @NotNull String label, @NotNull String[] args) {
        if (!sender.hasPermission("xythonscoreboard.admin")) {
            sender.sendMessage(ColorUtil.color("&cNo permission."));
            return true;
        }
        if (args.length == 0) {
            sender.sendMessage(ColorUtil.color("&bXythonScoreboard &7— /" + label + " <reload|toggle>"));
            return true;
        }
        switch (args[0].toLowerCase()) {
            case "reload" -> {
                plugin.reload();
                sender.sendMessage(ColorUtil.color("&aXythonScoreboard reloaded."));
            }
            case "toggle" -> {
                if (!(sender instanceof Player player)) {
                    sender.sendMessage(ColorUtil.color("&cPlayers only."));
                    return true;
                }
                plugin.data().toggleHidden(player.getUniqueId());
                if (plugin.data().isHidden(player.getUniqueId())) {
                    plugin.boards().removeBoard(player);
                    player.sendMessage(ColorUtil.color("&7Scoreboard &chidden&7."));
                } else {
                    plugin.boards().createBoard(player);
                    player.sendMessage(ColorUtil.color("&7Scoreboard &ashown&7."));
                }
            }
            default -> sender.sendMessage(ColorUtil.color("&cUnknown. Use reload or toggle."));
        }
        return true;
    }

    @Override
    public @Nullable List<String> onTabComplete(@NotNull CommandSender sender, @NotNull Command command, @NotNull String alias, @NotNull String[] args) {
        if (args.length == 1) {
            return Arrays.asList("reload", "toggle").stream()
                    .filter(s -> s.startsWith(args[0].toLowerCase()))
                    .collect(Collectors.toList());
        }
        return Collections.emptyList();
    }
}
'''

files["command/ToggleCommand.java"] = r'''package com.xython.scoreboard.command;

import com.xython.scoreboard.XythonScoreboard;
import com.xython.scoreboard.util.ColorUtil;
import org.bukkit.command.Command;
import org.bukkit.command.CommandExecutor;
import org.bukkit.command.CommandSender;
import org.bukkit.entity.Player;
import org.jetbrains.annotations.NotNull;

public final class ToggleCommand implements CommandExecutor {
    private final XythonScoreboard plugin;
    public ToggleCommand(XythonScoreboard plugin) { this.plugin = plugin; }

    @Override
    public boolean onCommand(@NotNull CommandSender sender, @NotNull Command command, @NotNull String label, @NotNull String[] args) {
        if (!(sender instanceof Player player)) {
            sender.sendMessage(ColorUtil.color("&cPlayers only."));
            return true;
        }
        if (!player.hasPermission("xythonscoreboard.use")) {
            player.sendMessage(ColorUtil.color("&cNo permission."));
            return true;
        }
        plugin.data().toggleHidden(player.getUniqueId());
        if (plugin.data().isHidden(player.getUniqueId())) {
            plugin.boards().removeBoard(player);
            player.sendMessage(ColorUtil.color("&7Scoreboard &chidden&7. &8(/sb to show)"));
        } else {
            plugin.boards().createBoard(player);
            player.sendMessage(ColorUtil.color("&7Scoreboard &ashown&7."));
        }
        return true;
    }
}
'''

files["util/ColorUtil.java"] = r'''package com.xython.scoreboard.util;

import org.bukkit.ChatColor;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public final class ColorUtil {
    private static final Pattern HEX = Pattern.compile("&#([A-Fa-f0-9]{6})");
    private ColorUtil() {}
    public static String color(String input) {
        if (input == null) return "";
        Matcher matcher = HEX.matcher(input);
        StringBuffer buffer = new StringBuffer();
        while (matcher.find()) {
            String hex = matcher.group(1);
            StringBuilder replacement = new StringBuilder("§x");
            for (char c : hex.toCharArray()) replacement.append('§').append(c);
            matcher.appendReplacement(buffer, replacement.toString());
        }
        matcher.appendTail(buffer);
        return ChatColor.translateAlternateColorCodes('&', buffer.toString());
    }
}
'''

for rel, content in files.items():
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content)
    print("wrote", path)
print("DONE")
PY

echo ""
echo "============================================"
echo " Project ready: $(pwd)/XythonScoreboard"
echo "============================================"
echo "Build with Maven:"
echo "  cd XythonScoreboard"
echo "  mvn -q package"
echo ""
echo "JAR: XythonScoreboard/target/XythonScoreboard-1.0.0.jar"
echo "============================================"
