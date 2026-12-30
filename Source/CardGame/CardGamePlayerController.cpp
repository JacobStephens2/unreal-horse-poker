#include "CardGamePlayerController.h"
#include "SHorseGameWidget.h"
#include "Widgets/SWeakWidget.h"
#include "Engine/GameViewportClient.h"
#include "Kismet/GameplayStatics.h"
#include "Sound/SoundBase.h"
#include "HAL/PlatformApplicationMisc.h"
#include "TimerManager.h"
#include "UnrealClient.h"
#include "Widgets/SWindow.h"

ACardGamePlayerController::ACardGamePlayerController()
{
	bShowMouseCursor = true;
}

void ACardGamePlayerController::BeginPlay()
{
	Super::BeginPlay();

	if (GEngine && GEngine->GameViewport)
	{
		GameWidget = SNew(SHorseGameWidget);

		GEngine->GameViewport->AddViewportWidgetContent(
			SNew(SWeakWidget).PossiblyNullContent(GameWidget.ToSharedRef()));

		// The table covers the whole window, so don't spend time drawing the empty level behind it.
		GEngine->GameViewport->bDisableWorldRendering = true;

#if PLATFORM_MAC
		// Window sizes are in real pixels, so a Retina screen needs twice as many for the same size window.
		// The game is only attached to its window after this, so wait for the next frame.
		GetWorldTimerManager().SetTimerForNextTick([]()
		{
			TSharedPtr<SWindow> Window = GEngine->GameViewport ? GEngine->GameViewport->GetWindow() : nullptr;
			if (!Window || Window->GetWindowMode() != EWindowMode::Windowed) return;
			// Any other size is one the player chose last time.
			const FVector2f Size = Window->GetClientSizeInScreen();
			if (FMath::RoundToInt(Size.X) != 1280 || FMath::RoundToInt(Size.Y) != 800) return;
			const FVector2f Position = Window->GetPositionInScreen();
			const float Scale = FPlatformApplicationMisc::GetDPIScaleFactorAtPoint(Position.X, Position.Y);
			if (Scale > 1.f)
			{
				FSystemResolution::RequestResolutionChange(
					FMath::RoundToInt(1280 * Scale), FMath::RoundToInt(800 * Scale), EWindowMode::Windowed);
			}
		});
#endif

		// Touch / mouse driven UI.
		FInputModeUIOnly InputMode;
		InputMode.SetWidgetToFocus(GameWidget);
		SetInputMode(InputMode);
		bShowMouseCursor = true;

		// Looping background music. SpawnSound2D returns an AudioComponent we keep
		// referenced (via the UPROPERTY) so the looping sound isn't orphaned.
		if (USoundBase* Music = LoadObject<USoundBase>(nullptr, TEXT("/Game/Audio/poker_theme.poker_theme")))
		{
			MusicComponent = UGameplayStatics::SpawnSound2D(this, Music, 0.68f);
		}
	}
}
