# Gothic Remake VR 0.3.501 · Руководство игрока

[English](README.md) · **Русский** · [Deutsch](README.de.md) · [Polski](README.pl.md) · [Español](README.es.md) · [Français](README.fr.md) · [Italiano](README.it.md) · [Português (Brasil)](README.pt-BR.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md)

**[Скачать для Windows](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Setup-Win64.zip)** · [Исходники](https://github.com/ANUNNAK7/Gothic-Remake-VR/releases/download/v0.3.501/GothicVR-0.3.501-Source.zip) · [Discord](https://discord.gg/gy4ZkfgCB) · [YouTube](https://www.youtube.com/@nibiruplanet/videos)

[Установка и обновление](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Install.ru.md) · [Управление на Quest](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/installer/release-guides/Controls.ru.md)

В **Gothic 1 Remake** можно увидеть Рудниковую долину глазами героя. Встреть чужой меч своим клинком, натяни тетиву до щеки или поймай брошенную вещь. Карабкайся по уступам, греби руками, готовь на костре, играй на лютне, оставляй пометки на картах и в книгах. Мольберт можно забрать с собой и рисовать там, где захочется остановиться.

Нужны Windows x64, Steam-версия **Build106_CL176207**, подключённый к ПК шлем и два контроллера. Обе руки работают через **OpenXR** и **OpenVR (SteamVR)**. Руководства доступны на десяти языках. Интерфейс мода поддерживает русский, английский, немецкий, польский и испанский.

**0.3.501** · Открытие и переключение кругов **B** и **Y** больше не прерывает ходьбу, бег и спринт.

## Управление и игровые механики

- В «Акробатике» нажми **X**, чтобы достать оружие, и ещё раз **X**, чтобы его убрать. В этой схеме нажатие правого стика больше не меняет оружие. В меню **X** по-прежнему возвращает назад.
- **Две схемы управления.** По умолчанию включена «Акробатика». Нажми **Y** у левого запястья и сожми хват на значке. Рюкзак сверху открывает инвентарь, справа внизу — пауза, сохранение и загрузка, слева внизу — карта. Оружие и вещи остались в правом круге **B**. Прежнюю раскладку можно выбрать в настройках VR под названием «Классика».
- **Ходьба, бег и спринт.** Для бега отклони левый стик сильнее. Для спринта дважды толкни его до упора в одну сторону и удерживай второй наклон. После подбора и обыска можно продолжать идти, не возвращая стик в центр. Двигаться можно и при извлечении стрелы, и при натяжении тетивы.
- **Кувырок.** Изучи акробатику, отклони левый стик и дважды сожми левый хват, отпустив его между нажатиями. По умолчанию камера следует за головой героя. Для ровного горизонта отключи «Камеру кувырка». В новых профилях порог доворота корпуса составляет 30°.
- **Бой на мечах.** Удар по клинку может вызвать блок, даже если противник ещё не поднял защиту. При столкновении оружие отклоняется. Умелые бойцы быстрее отвечают после блока. Точнее распознаются парирования и попадания по открытым частям тела.
- **Лук.** При натянутой тетиве плечи быстрее следуют за руками. Правый локоть меньше выворачивается при резком переносе прицела с кистью у щеки.
- **Еда из мира.** При первом укусе поднятой моркови, колбасы и другой еды рука вовремя отпускает исходный предмет при зачислении в инвентарь. Это снижает риск зависания и рывка кисти.

**Обновление с 0.3.500** · В лаунчере выбери «Проверить обновления» → «Открыть новую версию 0.3.501 на GitHub». Закрой Gothic, распакуй весь архив для Windows в новую папку и запусти **Setup.exe**. Пользуйся новым ярлыком **GothicVR 0.3.501**.

## Первый запуск

1. Запусти Gothic один раз без шлема и закрой игру. Полностью распакуй **GothicVR-0.3.501-Setup-Win64.zip**. Для подробных лиц, мольбертов, текстур и звуков ладоней запусти **AssetTools/Prepare-PlayerAssets.cmd** на своей копии игры или укажи при установке уже подготовленную для 0.3.500 папку.
2. Открой **Setup.exe**. Выбери папку с **G1R** и, если есть, папку дополнительных ресурсов. Нажми «Установить», затем «Режим VR…». Для OpenVR запусти SteamVR. Подключи оба контроллера и выбери «Играть в VR». Если игра покажет список модов, включи **GothicVRBridge**.
3. В главном меню нажми правый стик **R3** для настроек VR. Выбери «Стоя» или «Сидя», затем «Автокалибровка рук» и **A**. Смотри прямо, разведи руки на уровне плеч и задержись на секунду. Высота глаз сохраняется отдельно для каждого режима. Сидя отклони правый стик вниз, чтобы дотянуться до пола, и повтори, чтобы встать.
4. В мире нажми **A** для взаимодействия или удерживай боковой хват, чтобы нести предмет в руке. Отпусти у груди или над плечом, чтобы убрать его в сумку. Открой инвентарь через **Y**, наведи правую руку на предмет и нажми курок. Отпусти его и щёлкни по ячейке. Чтобы достать назначенную вещь, выбери хватом эту ячейку в круге **B**.

## Картинка и комфорт

Для сохранения текущего масштаба рендера выбери **Optimizer**. Профили DLSS 58% и 50% снижают детализацию ради скорости. **VD / OFXR · 45 FPS** меняет масштаб в зависимости от нагрузки. Для отмены выбери настройки игры. Метрики в настройках VR показывают игровой FPS и время кадра. Если вращение при кувырке мешает, отключи «Камеру кувырка». Сам кувырок останется доступен.

![Facing an opponent with a sword on a forest road](https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/01-Melee.png)

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/02-Magic.png" width="49%" alt="Casting a blue spell from the palm of the hand" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/03-Lute.png" width="49%" alt="Playing the lute in camp" /></a>
</p>

<p>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/04-Bow.png" width="49%" alt="Drawing a bow on a wooden bridge at night" /></a>
  <a href="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png"><img src="https://raw.githubusercontent.com/ANUNNAK7/Gothic-Remake-VR/v0.3.501/Nexus-Screenshots/05-Old-Camp.png" width="49%" alt="The gates of the Old Camp" /></a>
</p>

[MIT](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/COPYING) · [Third-party notices](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/THIRD_PARTY.md) · [Development](https://github.com/ANUNNAK7/Gothic-Remake-VR/blob/v0.3.501/DEVELOPMENT.md)

Anunnak & Codex
