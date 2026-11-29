"""Store-specific providers.

As of the research in docs/DATA_SOURCES_RESEARCH.md none of the Polish grocery chains offers a public,
documented API for regular prices or promotions that permits commercial reuse. Scraping websites/apps
or bypassing authentication/CAPTCHA is explicitly out of scope. These providers therefore report
`available=False` with a reason until a permitted source (partnership, licensed feed) is configured.
They are NOT fakes: calling fetch_offers raises ProviderUnavailable instead of inventing data.
"""

from datetime import date

from app.providers.base import NormalizedOffer, ProviderStatus, ProviderUnavailable, StoreDataProvider

_REASON = (
    "No public API or licence for automated price/promotion data identified. Requires a partnership "
    "or licensed data feed. Use Manual Import (CSV/JSON) meanwhile."
)


class _UnintegratedStoreProvider(StoreDataProvider):
    store_code: str
    kind = "provider"

    def status(self) -> ProviderStatus:
        return ProviderStatus(
            self.code,
            self.name,
            False,
            self.kind,
            False,
            [],
            reason=_REASON,
            research_ref=f"docs/DATA_SOURCES_RESEARCH.md#{self.store_code}",
        )

    def fetch_offers(self, today: date) -> list[NormalizedOffer]:
        raise ProviderUnavailable(_REASON)


def _make(store_code: str, display: str):
    return type(
        f"{display.replace('.', '').replace(' ', '')}Provider",
        (_UnintegratedStoreProvider,),
        {"code": f"{store_code}_api", "name": f"{display} (official data)", "store_code": store_code},
    )


BiedronkaProvider = _make("biedronka", "Biedronka")
LidlProvider = _make("lidl", "Lidl")
KauflandProvider = _make("kaufland", "Kaufland")
AldiProvider = _make("aldi", "Aldi")
AuchanProvider = _make("auchan", "Auchan")
CarrefourProvider = _make("carrefour", "Carrefour")
NettoProvider = _make("netto", "Netto")
DinoProvider = _make("dino", "Dino")
StokrotkaProvider = _make("stokrotka", "Stokrotka")
ZabkaProvider = _make("zabka", "Zabka")
IntermarcheProvider = _make("intermarche", "Intermarche")
LeclercProvider = _make("leclerc", "E.Leclerc")

STORE_PROVIDERS = [
    BiedronkaProvider,
    LidlProvider,
    KauflandProvider,
    AldiProvider,
    AuchanProvider,
    CarrefourProvider,
    NettoProvider,
    DinoProvider,
    StokrotkaProvider,
    ZabkaProvider,
    IntermarcheProvider,
    LeclercProvider,
]
