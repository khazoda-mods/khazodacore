package com.khazoda.core.config.screen;

import com.khazoda.core.config.KhazConfig;
import net.minecraft.client.Minecraft;
import net.minecraft.client.gui.GuiGraphicsExtractor;
import net.minecraft.client.gui.components.ContainerObjectSelectionList;
import net.minecraft.client.gui.components.events.GuiEventListener;
import net.minecraft.client.gui.narration.NarratableEntry;
import net.minecraft.network.chat.Component;
import net.minecraft.network.chat.Style;

import java.util.List;

final class KhazConfigList extends ContainerObjectSelectionList<KhazConfigList.Row> {
  private static final int MAX_ROW_WIDTH = 500;

  KhazConfigList(Minecraft minecraft, int width, int height, int y, int itemHeight, KhazConfig config, Runnable validityChanged) {
    super(minecraft, width, height, y, itemHeight);
    for (KhazConfig.Element element : config.elements()) {
      if (element instanceof KhazConfig.Entry<?> entry) {
        addEntry(new KhazConfigRow(config, entry, validityChanged));
      } else if (element instanceof KhazConfig.Section(String title, Style style)) {
        addEntry(new SectionRow(title, style));
      }
    }
  }

  @Override
  public int getRowWidth() {
    return Math.min(MAX_ROW_WIDTH, getWidth() - 20);
  }

  void save() {
    for (Row row : children()) {
      row.save();
    }
  }

  boolean isValid() {
    for (Row row : children()) {
      if (!row.isValid()) {
        return false;
      }
    }
    return true;
  }

  abstract static class Row extends ContainerObjectSelectionList.Entry<Row> {
    boolean isValid() {
      return true;
    }

    void save() {
    }
  }

  private static final class SectionRow extends Row {
    private final Component title;

    private SectionRow(String title, Style style) {
      this.title = Component.literal(title).setStyle(style);
    }

    @Override
    public void extractContent(GuiGraphicsExtractor graphics, int mouseX, int mouseY, boolean hovered, float partialTick) {
      graphics.enableScissor(getContentX(), getContentY(), getContentRight(), getContentBottom());
      graphics.centeredText(Minecraft.getInstance().font, title, getContentXMiddle(), getContentY() + 7, 0xFFFFFFFF);
      graphics.horizontalLine(getContentX(), getContentRight() - 1, getContentBottom() - 3, 0xFF666666);
      graphics.disableScissor();
    }

    @Override
    public List<? extends GuiEventListener> children() {
      return List.of();
    }

    @Override
    public List<? extends NarratableEntry> narratables() {
      return List.of();
    }
  }
}
